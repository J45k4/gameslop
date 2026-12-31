// macOS FFI adapter for the retained packet in the SDK pinned by flexscript.lock.
// A device belongs to one scene. Assets are immutable for that lifetime.
#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <mach-o/getsect.h>
#include <dlfcn.h>
#include <unordered_map>
#include <memory>

using Word = uintptr_t;
struct Asset { void *data; Word bytes, vertices, width, height; };
struct Command { Word pass; Asset *mesh; Asset **maps; Word start, count; };
struct Range { Word first, count; };
struct Packet {
    Word width,height,rgb,shadowSize;
    char *uniforms,*instances;
    Word count;
    Range *ranges;
    Word rangeCount;
    Command *commands;
    Word draws,operations,opCount,unused,post,refresh,flags,serial,visible,mask,clear;
    Asset *environment;
};
static_assert(offsetof(Packet,environment)==168 && sizeof(Command)==40);

struct Device {
    id<MTLDevice> gpu;
    id<MTLCommandQueue> queue;
    id<MTLBuffer> instances, result;
    id<MTLTexture> output, depth, shadow, white, msaa;
    NSUInteger samples=1;
    id<MTLRenderPipelineState> solid, blend, caster, sky;
    id<MTLDepthStencilState> write, read, overlay;
    std::unordered_map<Asset*,id<MTLBuffer>> meshes;
    std::unordered_map<Asset*,id<MTLTexture>> textures;

    id<MTLTexture> depthMap(Word w,Word h,NSUInteger count=1) {
        auto d=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatDepth32Float width:w height:h mipmapped:NO];
        d.usage=MTLTextureUsageRenderTarget|MTLTextureUsageShaderRead;
        if(count>1) {
            d.textureType=MTLTextureType2DMultisample;
            d.sampleCount=count;
            d.usage=MTLTextureUsageRenderTarget;
            d.storageMode=MTLStorageModeMemoryless;
        }
        if(count==1) d.storageMode=MTLStorageModePrivate;
        return [gpu newTextureWithDescriptor:d];
    }
    id<MTLTexture> upload(void *data,Word w,Word h) {
        auto d=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm width:w height:h mipmapped:NO];
        d.storageMode=MTLStorageModeShared;
        d.usage=MTLTextureUsageShaderRead;
        auto t=[gpu newTextureWithDescriptor:d];
        [t replaceRegion:MTLRegionMake2D(0,0,w,h) mipmapLevel:0 withBytes:data bytesPerRow:w*4];
        return t;
    }
    id<MTLTexture> texture(Asset *a) {
        if(!a) return white;
        auto &t=textures[a];
        if(!t) t=upload(a->data,a->width,a->height);
        return t;
    }
    bool setup(Word w,Word h,Word capacity) {
        gpu=MTLCreateSystemDefaultDevice();
        if(!gpu || !gpu.hasUnifiedMemory) return false;
        queue=[gpu newCommandQueue];
        if([gpu supportsTextureSampleCount:4]) samples=4;
        Dl_info info{};
        if(!dladdr((void*)&dlanchor,&info)) return false;
        unsigned long length=0;
        auto bytes=getsectiondata((const mach_header_64*)info.dli_fbase,"__TEXT","__scene",&length);
        if(!bytes || !length) return false;
        NSString *src=[[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];
        NSError *err=nil;
        auto lib=[gpu newLibraryWithSource:src options:nil error:&err];
        if(!lib){NSLog(@"Metal shader: %@",err);return false;}
        auto pipeline=[&](NSString *vs,NSString *fs,bool color,bool alpha){
            auto d=[MTLRenderPipelineDescriptor new];
            d.vertexFunction=[lib newFunctionWithName:vs];
            d.fragmentFunction=[lib newFunctionWithName:fs];
            d.depthAttachmentPixelFormat=MTLPixelFormatDepth32Float;
            if(color) {
                d.rasterSampleCount=samples;
                auto c=d.colorAttachments[0];
                c.pixelFormat=MTLPixelFormatRGBA8Unorm;
                c.blendingEnabled=alpha;
                c.sourceRGBBlendFactor=MTLBlendFactorSourceAlpha;
                c.destinationRGBBlendFactor=MTLBlendFactorOneMinusSourceAlpha;
            }
            NSError *error=nil;
            auto p=[gpu newRenderPipelineStateWithDescriptor:d error:&error];
            if(!p) NSLog(@"Metal pipeline: %@",error);
            return p;
        };
        solid=pipeline(@"scene",@"surface",true,false);
        blend=pipeline(@"scene",@"surface",true,true);
        caster=pipeline(@"scene",@"caster",false,false);
        sky=pipeline(@"horizon",@"sky",true,false);
        auto state=[&](bool writable,bool always) {
            auto d=[MTLDepthStencilDescriptor new];
            d.depthCompareFunction=always?MTLCompareFunctionAlways:MTLCompareFunctionLessEqual;
            d.depthWriteEnabled=writable;
            return [gpu newDepthStencilStateWithDescriptor:d];
        };
        write=state(true,false); read=state(false,false); overlay=state(false,true);
        instances=[gpu newBufferWithLength:capacity*80 options:MTLResourceStorageModeShared];
        result=[gpu newBufferWithLength:w*h*4 options:MTLResourceStorageModeShared];
        auto d=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm width:w height:h mipmapped:NO];
        d.usage=MTLTextureUsageRenderTarget;
        d.storageMode=MTLStorageModePrivate;
        output=[gpu newTextureWithDescriptor:d];
        if(samples>1) {
            d.textureType=MTLTextureType2DMultisample;
            d.sampleCount=samples;
            d.storageMode=MTLStorageModeMemoryless;
            msaa=[gpu newTextureWithDescriptor:d];
            if(!msaa) return false;
        }
        depth=depthMap(w,h,samples);
        uint32_t pixel=0xffffffff;
        white=upload(&pixel,1,1);
        if(!queue || !solid || !blend || !caster || !sky || !write || !read || !overlay ||
           !instances || !result || !output || !depth || !white) return false;
        fprintf(stderr,"Metal: %s (%lux%lu, %lux MSAA)\n",gpu.name.UTF8String,w,h,samples);
        return true;
    }
    static void dlanchor() {}
    bool render(Packet &p) {
        if(p.width!=output.width || p.height!=output.height || p.count>instances.length/80) return false;
        for(Word i=0;i<p.rangeCount;i++) {
            auto r=p.ranges[i];
            if(r.first+r.count>p.count) return false;
            memcpy((char*)instances.contents+r.first*80,p.instances+r.first*80,r.count*80);
        }
        auto cb=[queue commandBuffer];
        if(!cb) return false;
        if(!shadow || (p.shadowSize && shadow.width!=p.shadowSize))
            shadow=depthMap(p.shadowSize?:1,p.shadowSize?:1);
        if(!shadow) return false;
        Word i=0;
        for(int stage=p.refresh?0:1;stage<=1;stage++) {
            auto d=[MTLRenderPassDescriptor renderPassDescriptor];
            d.depthAttachment.texture=stage?depth:shadow;
            d.depthAttachment.loadAction=MTLLoadActionClear;
            d.depthAttachment.clearDepth=1;
            d.depthAttachment.storeAction=stage?MTLStoreActionDontCare:MTLStoreActionStore;
            if(stage) {
                auto c=d.colorAttachments[0];
                c.texture=msaa?:output;
                if(msaa) c.resolveTexture=output;
                c.loadAction=MTLLoadActionClear;
                c.storeAction=msaa?MTLStoreActionMultisampleResolve:MTLStoreActionStore;
                c.clearColor=MTLClearColorMake((p.rgb>>16)/255.,((p.rgb>>8)&255)/255.,(p.rgb&255)/255.,1);
            }
            auto enc=[cb renderCommandEncoderWithDescriptor:d];
            if(!enc) return false;
            auto uniform=[&](Word pass){
                [enc setVertexBytes:p.uniforms+pass*256 length:256 atIndex:2];
                [enc setFragmentBytes:p.uniforms+pass*256 length:256 atIndex:2];
            };
            if(stage) {
                auto env=texture(p.environment);
                if(!env) return false;
                [enc setFragmentTexture:env atIndex:1];
                [enc setFragmentTexture:shadow atIndex:2];
                if(p.flags&512) {
                    [enc setRenderPipelineState:sky]; uniform(6);
                    [enc setDepthStencilState:overlay];
                    [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];
                }
            }else [enc setDepthBias:0.00005 slopeScale:1.0 clamp:0.002];
            [enc setVertexBuffer:instances offset:0 atIndex:1];
            Word last=~Word(0);
            for(;i<p.draws;i++) {
                auto &cmd=p.commands[i];
                auto pass=cmd.pass;
                if(!stage && pass) break;
                if(pass>5 || pass==1 || cmd.start+cmd.count>p.count) return false;
                if(pass!=last) {
                    uniform(pass);
                    [enc setRenderPipelineState:!stage?caster:(pass>=3?blend:solid)];
                    [enc setDepthStencilState:pass==5?overlay:(pass>=3?read:write)];
                    last=pass;
                }
                auto a=cmd.mesh;
                auto &buf=meshes[a];
                if(!buf) buf=[gpu newBufferWithBytes:a->data length:a->bytes options:MTLResourceStorageModeShared];
                auto tex=texture(cmd.maps?cmd.maps[0]:nullptr);
                if(!buf || !tex) return false;
                [enc setVertexBuffer:buf offset:0 atIndex:0];
                [enc setFragmentTexture:tex atIndex:0];
                [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:a->vertices
                     instanceCount:cmd.count baseInstance:cmd.start];
            }
            [enc endEncoding];
        }
        // SDL composites the existing HUD on top of the completed RGBA frame.
        auto blit=[cb blitCommandEncoder];
        if(!blit) return false;
        [blit copyFromTexture:output sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake(0,0,0)
             sourceSize:MTLSizeMake(p.width,p.height,1) toBuffer:result destinationOffset:0
             destinationBytesPerRow:p.width*4 destinationBytesPerImage:p.width*p.height*4];
        [blit endEncoding];
        [cb commit]; [cb waitUntilCompleted];
        if(cb.status!=MTLCommandBufferStatusCompleted){NSLog(@"Metal frame: %@",cb.error);return false;}
        return true;
    }
};
extern "C" Word flex_metal_create(Word w,Word h,Word capacity) {
    @autoreleasepool {
        auto d=std::make_unique<Device>();
        if(!d->setup(w,h,capacity)) return 0;
        return Word(d.release());
    }
}
extern "C" Word flex_metal_draw(Device *d,Packet *packet) {
    @autoreleasepool {return d->render(*packet)?Word(d->result.contents):0;}
}
extern "C" Word flex_metal_free(Device *d) {
    @autoreleasepool {delete d;return 0;}
}

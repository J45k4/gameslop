#include <metal_stdlib>
using namespace metal;

// Flexscript schedule.flex, en_uniform and en_instance.
struct Frame {
    float4x4 vp, light;
    float4 eye, sun, env, key, settings, extra, pan, forward;
};
struct Vertex { packed_float3 p, n; packed_float2 uv; };
struct Instance { float4 x,y,z,tint,material; };
struct Hit {
    float4 pos [[position]];
    float3 world, normal;
    float2 uv;
    float4 tint [[flat]], material [[flat]];
};
vertex Hit scene(uint i [[vertex_id]], uint j [[instance_id]],
                 device const Vertex *mesh [[buffer(0)]],
                 device const Instance *objects [[buffer(1)]],
                 constant Frame &f [[buffer(2)]]) {
    Instance a=objects[j];
    float4 v=float4(mesh[i].p,1);
    float3 n=mesh[i].n;
    Hit h;
    h.world=float3(dot(a.x,v),dot(a.y,v),dot(a.z,v));
    h.normal=float3(dot(a.x.xyz,n),dot(a.y.xyz,n),dot(a.z.xyz,n));
    h.uv=mesh[i].uv; h.tint=a.tint; h.material=a.material;
    h.pos=(f.settings.x==0 ? f.light : f.vp)*float4(h.world,1);
    h.pos.z=(h.pos.z+h.pos.w)*0.5;
    return h;
}
constexpr sampler linearClamp(filter::linear,address::clamp_to_edge);
constexpr sampler tile(filter::linear,address::repeat);
float3 curve(float3 c) {
    c=max(c,0.0);
    return pow(saturate(c*(2.51*c+0.03)/(c*(2.43*c+0.59)+0.14)),float3(1.0/2.2));
}
float3 probe(texture2d<float> atlas, float3 d, float turn, int level) {
    float2 uv=float2(fract(0.5+atan2(d.z,d.x)*0.15915494+turn),acos(clamp(d.y,-1.0,1.0))*0.31830989);
    int w=512>>min(3,level);
    float2 origin=level==8 ? float2(256,256) : float2(max(level-3,0)*64,512-w);
    float2 st=(origin+0.5+uv*float2(w-1,w/2-1))/512.0;
    float3 c=atlas.sample(linearClamp,st).rgb;
    return c*c*32;
}
struct Sky { float4 pos [[position]]; float3 ray; };
vertex Sky horizon(uint i [[vertex_id]], constant Frame &f [[buffer(2)]]) {
    float2 p=float2(i==1?3:-1,i==2?3:-1);
    float4x4 m=transpose(f.vp);
    return {float4(p,1,1),m[3].xyz+p.x*m[0].xyz/dot(m[0].xyz,m[0].xyz)+p.y*m[1].xyz/dot(m[1].xyz,m[1].xyz)};
}
fragment float4 sky(Sky s [[stage_in]],constant Frame &f [[buffer(2)]],texture2d<float> atlas [[texture(1)]]) {
    return float4(curve(probe(atlas,normalize(s.ray),f.env.y,int(round(f.env.z)))*f.env.w*f.settings.z),1);
}
fragment void caster(Hit h [[stage_in]], texture2d<float> tex [[texture(0)]]) {
    if(h.tint.a<0 && tex.sample(linearClamp,h.uv).a < -h.tint.a) discard_fragment();
}
fragment float4 surface(Hit h [[stage_in]], constant Frame &f [[buffer(2)]],
                        texture2d<float> tex [[texture(0)]], texture2d<float> atlas [[texture(1)]],
                        depth2d<float> shadow [[texture(2)]]) {
    int flags=int(floor(h.material.y*0.5));
    float4 t=flags>=8 ? tex.sample(tile,h.uv) : tex.sample(linearClamp,h.uv);
    if(h.tint.a<0 && t.a < -h.tint.a) discard_fragment();
    float alpha=h.tint.a<0 ? 1 : h.tint.a;
    if(flags&4) alpha*=t.a;
    float3 base=h.tint.rgb*t.rgb;
    if(f.settings.x==5) return float4(base,alpha);
    base*=base;
    float3 n=normalize(h.normal), v=normalize(f.eye.xyz-h.world);
    if(dot(n,v)<0) n=-n;
    float3 l=f.sun.xyz;
    float nv=max(dot(n,v),0.001), nl=saturate(dot(n,l));
    float rough=clamp(h.material.y-2*flags,0.12,1.0), metal=saturate(h.material.z);
    float3 f0=mix(float3(0.04),base,metal);
    float3 fresnel=mix(f0,float3(1),pow(1-nv,5.0));
    float3 diffuse=base*(1-metal);
    float3 env=float3(0.36), ambient=float3(0.555);
    if(f.settings.w>=1) {
        env=probe(atlas,reflect(-v,n),f.env.y,int(round(rough*7)));
        ambient=probe(atlas,n,f.env.y,8);
    }
    float visibility=1;
    if(f.settings.y>0 && nl>0) {
        float4 clip=f.light*float4(h.world,1);
        float3 q=clip.xyz/clip.w*float3(0.5,-0.5,0.5)+0.5;
        constexpr sampler pcf(filter::linear,address::clamp_to_edge,compare_func::less_equal);
        if(all(q>=0) && all(q<=1))
            visibility=shadow.sample_compare(pcf,q.xy,q.z-(0.22+0.9*(1-nl))/f.settings.y);
    }
    float nh=saturate(dot(n,normalize(v+l)));
    float a=rough*rough; a*=a;
    float den=nh*nh*(a-1)+1;
    float spec=min(12.0,a/(4*den*den*max(nv,0.15)));
    float3 lit=(diffuse*ambient+env*fresnel)*f.sun.w;
    lit+=(diffuse+spec*f0)*f.key.rgb*(f.key.w*nl*visibility);
    float emission=max(h.material.x,0.0);
    return float4(curve((lit*(1-saturate(emission))+base*emission)*f.settings.z),alpha);
}

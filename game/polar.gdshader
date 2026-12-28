shader_type sky;

float field_hash(vec2 p) {
    vec3 a=fract(vec3(p.xyx)*vec3(0.107,0.113,0.137));
    a+=dot(a,a.yzx+19.19);
    return fract((a.x+a.y)*a.z);
}

void sky() {
    vec3 d=normalize(EYEDIR);
    float lat=max(0.0,d.y);
    float az=atan(d.z,d.x);
    float t=TIME*0.14;
    vec3 horizon=vec3(.22,.38,.54);
    vec3 zenith=vec3(.035,.052,.17);
    vec3 col=mix(horizon,zenith,smoothstep(.0,.68,sqrt(lat)));
    float haze=.68+.32*cos(4.0*az-t);
    // Fine points remain dim so the scene's bright beacons lead the eye.
    vec2 p=d.xz/(.42+lat)*89.;
    float dice=field_hash(floor(p));
    vec2 v=fract(p)-.5;
    float star=(1.-smoothstep(.022,.18,length(v)))*step(.983,dice)*smoothstep(.08,.42,lat);
    col+=vec3(.62,.8,1.)*star*(.79+.21*sin(7.*t+600.*dice));
    // Soft curtains with an intermittent bright lower edge.
    float wave=.265+.078*sin(az*4.+t)+.053*cos(az*7.-t*2.)+.028*sin(az*13.+t*1.75);
    float dist=lat-wave;
    float glow=exp(-abs(dist)*11.)*.46+smoothstep(-.02,.015,dist)*exp(-max(0.,dist)*6.);
    float filament=.68+.17*sin(109.*az+lat*3.+t*2.4)+.15*sin(47.*az-lat*1.3-t);
    float band=glow*haze*smoothstep(.04,.22,lat)*(.55+.45*filament);
    vec3 tint=mix(vec3(.14,.82,.72),vec3(.55,.22,.91),smoothstep(-.08,.36,dist+.08*sin(az*3.-t)));
    col+=tint*band*.63;
    vec3 moon=normalize(vec3(.86,.322,-.343));
    float halo=length(d-moon);
    col+=vec3(.15,.22,.36)*exp(-halo*11.);
    col=mix(col,vec3(.93,1.,1.),1.-smoothstep(.042,.045,halo));
    COLOR=col;
}


shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Geometry carries palette color, metal content and emissive strength.
// Projection follows world space so adjacent courses weather together.
varying vec3 world;
varying vec3 face;
void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    face = MODEL_NORMAL_MATRIX * NORMAL;
}
float grain(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}
float field(vec2 p) {
    vec2 i = floor(p);
    vec2 t = fract(p);
    t = t*t*(3.0-2.0*t);
    return mix(mix(grain(i), grain(i + vec2(1,0)), t.x),
        mix(grain(i + vec2(0,1)), grain(i + 1.0), t.x), t.y);
}
float interior(vec2 p, vec2 center, vec2 extent) {
    vec2 clearance = extent - abs(p - center);
    return min(clearance.x, clearance.y);
}
float room_occlusion(vec3 p) {
    vec2 f = p.xz;
    if(f.x>690.) {
        float m=interior(f,vec2(748.,93.),vec2(48.,5.));
        m=max(m,interior(f,vec2(730.,93.),vec2(10.,9.)));
        m=max(m,interior(f,vec2(768.,93.),vec2(10.,9.)));
        m=max(m,interior(f,vec2(810.,93.),vec2(14.,11.)));
        return .45+.55*smoothstep(-.25,2.6,m+p.y);
    }
    if(f.x>620.) return 1.;
    if(f.x > 450.) {
        float m=interior(f,vec2(485.,93.),vec2(25.,7.));
        m=max(m,interior(f,vec2(528.,93.),vec2(18.,14.)));
        m=max(m,interior(f,vec2(556.,93.),vec2(10.,3.)));
        m=max(m,interior(f,vec2(588.,93.),vec2(8.,6.)));
        return .46+.54*smoothstep(-.22,2.2,m+p.y);
    }
    if (f.x > 230.) {
        float m = interior(f,vec2(271.,56.),vec2(31.,5.));
        m = max(m,interior(f,vec2(275.,56.),vec2(7.)));
        m = max(m,interior(f,vec2(293.,56.),vec2(11.,9.)));
        m = max(m,interior(f,vec2(300.,75.),vec2(4.,16.)));
        m = max(m,interior(f,vec2(302.,93.),vec2(10.,8.)));
        m = max(m,interior(f,vec2(333.,93.),vec2(34.,3.)));
        m = max(m,interior(f,vec2(337.,93.),vec2(11.,9.)));
        m = max(m,interior(f,vec2(375.,93.),vec2(13.,10.)));
        m = max(m,interior(f,vec2(420.,93.),vec2(10.)));
        return .45+.55*smoothstep(-.22,2.3,m+p.y);
    }
    if (f.x > 32.) {
        float margin = interior(f,vec2(76.,0.),vec2(36.,4.));
        margin = max(margin,interior(f,vec2(108.,28.),vec2(4.,31.)));
        margin = max(margin,interior(f,vec2(151.,56.),vec2(51.,4.)));
        margin = max(margin,interior(f,vec2(108.,56.),vec2(8.)));
        margin = max(margin,interior(f,vec2(153.,56.),vec2(7.,8.)));
        margin = max(margin,interior(f,vec2(195.,56.),vec2(7.,8.)));
        margin = max(margin,interior(f,vec2(195.,76.),vec2(4.,18.)));
        margin = max(margin,interior(f,vec2(195.,99.),vec2(10.,16.)));
        return .42+.58*smoothstep(-.22,2.1,margin+p.y);
    }
    float edge = interior(f, vec2(0.), vec2(7.));
    edge = max(edge, interior(f, vec2(0.), vec2(17., 2.5)));
    // The two galleries share a pair of narrow paths around a masonry spine.
    if (f.x < -10.) {
        edge = max(edge, interior(f, vec2(-20.,0.), vec2(7.)));
        edge = max(edge, interior(vec2(f.x,abs(f.y)), vec2(-36.,4.5), vec2(12.,2.5)));
        edge = max(edge, interior(f, vec2(-52.,0.), vec2(7.)));
        edge = max(edge, interior(f, vec2(-66.,0.), vec2(10.,2.5)));
        edge = max(edge, interior(f, vec2(-77.5,0.), vec2(4.5,5.)));
    }
    edge = max(edge, interior(f, vec2(18.5,0.), vec2(5.5,6.)));
    edge = max(edge, interior(f, vec2(0.,-10.5), vec2(4.5,7.)));
    edge = max(edge, interior(f, vec2(0.,-22.), vec2(9.,8.)));
    float shade = .34+.38*smoothstep(.0,.94,edge+p.y)+.28*smoothstep(.0,2.8,edge+p.y);
    // Soft contact beneath the cot frames, counter and workshop benches.
    float counter = interior(f, vec2(-77.5,-4.44), vec2(4.08,.56));
    float rest = interior(f,vec2(-81.36,.47),vec2(.57,4.23));
    float bench = interior(f,vec2(18.5,-5.46),vec2(4.44,.53));
    return shade * (1.0-.60*smoothstep(-.38,.15,max(bench,max(counter,rest))-p.y));
}
void fragment() {
    vec3 n = abs(face);
    vec2 p = n.y > max(n.x, n.z) ? world.xz :
        vec2(n.x > n.z ? world.z : world.x, world.y);
    vec2 w = mat2(vec2(.68, .73), vec2(-.73, .68)) * p;
    float vein = field(w * 1.6);
    float rough = field(p * 5.5 + vein * 1.8);
    float flake = field(w * 17.5 + rough);
    float grit = grain(floor(p*80.0));
    float pixel = max(fwidth(p).x, fwidth(p).y);
    grit = mix(grit,.5,smoothstep(.012,.033,pixel));
    float patch = field(world.xz * .43 + world.y * .22 + rough * .25);
    float moss = smoothstep(.65,.86,patch*.77+vein*.18+grit*.05);
    float damp = smoothstep(.61,.78,patch*.8 + rough*.2);
    float height = rough*.41 + flake*.19 + grit*.062 + vein*.36;
    vec3 base = COLOR.rgb;
    float metal = max(0.0, UV.x);
    // Negative channel values distinguish enamel, vinyl and fabric from rock.
    bool fitted = UV.x < -.5;
    bool vinyl = UV.x < -1.5 && UV.x > -2.5;
    bool cloth = UV.x < -2.5;
    // Color is authored as sRGB. Compatibility lighting runs in sRGB.
    base = pow(base, vec3(OUTPUT_IS_SRGB ? 1.62 : 2.26));
    float stains = (height-.52)*.67 + (patch-.5)*.39;
    float pits = 1.0 - smoothstep(.09,.25,flake*.78+grit*.22);
    float mineral = 1.0-smoothstep(.0,.037+pixel,abs(vein+rough*.13-.57));
    float weather = fitted ? .0 : (1.0-metal*.83);
    base = mix(base, base*vec3(.50,.82,.52), moss*weather);
    base *= 1.0 + (stains - pits*.22 - damp*.21 + mineral*.105*rough)*weather;
    if (fitted) {
        float scuff = vinyl ? .21 : .09;
        base *= 1.0 + (grit-.5)*.10 + (patch+vein-1.0)*scuff;
        if (cloth) base *= 1.0 + (flake-.5)*.09;
    }
    // Derivative bump gives each paving stone broken, glancing highlights.
    vec3 dpdx = dFdx(VERTEX), dpdy = dFdy(VERTEX);
    vec3 r1 = cross(dpdy, NORMAL), r2 = cross(NORMAL, dpdx);
    float det = dot(dpdx,r1);
    vec3 gradient = (r1*dFdx(height) + r2*dFdy(height)) * sign(det);
    NORMAL = normalize(NORMAL * max(.000001,abs(det)) - gradient*mix(.001,.011,weather));
    ALBEDO = base * room_occlusion(world);
    METALLIC = metal*.58;
    ROUGHNESS = clamp(.79 + (grit-.5)*.10 - metal*.27 - damp*.37, .38, .95);
    if (fitted) ROUGHNESS = cloth ? .93 : (vinyl ? .52 : .64);
    SPECULAR = fitted ? .19 : .24;
    EMISSION = base * UV.y;
}

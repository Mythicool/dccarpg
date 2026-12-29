shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 hue : source_color = vec3(1.0,.4,.08);
uniform float phase = 0.0;
uniform float flame = 1.0;

void vertex() {
    // Camera-facing quads, scaled in world units.
    MODELVIEW_MATRIX = mat4(vec4(length(MODEL_MATRIX[0].xyz),0,0,0),
        vec4(0,length(MODEL_MATRIX[1].xyz),0,0), vec4(0,0,1,0), MODELVIEW_MATRIX[3]);
}
void fragment() {
    vec2 uv = UV*2.0-1.0;
    float t = TIME*6.0 + phase;
    float pulse = .93 + .045*sin(t) + .025*sin(2.4*t);
    if (flame < -.5) {
        // Steam above a boiler. Fade each puff before it reaches the quad edge.
        float vapor = 0.;
        for (int i=0; i<3; i++) {
            float seed = float(i)/3.;
            float age = fract(t*.093+seed);
            float center = .23*age*sin(age*4.+phase+seed*11.);
            vec2 diff = uv-vec2(center,.81-age*1.44);
            float radius = .13+.30*age;
            vapor += (1.-smoothstep(.0,radius,length(diff))) * (1.-age) * smoothstep(.0,.16,age);
        }
        ALBEDO = hue;
        ALPHA = .29*vapor;
    } else if (flame < .5) {
        float halo = pow(max(0.0,1.0-length(uv)),3.7);
        // Moving sparks share the existing glow quad, no emitters or lights.
        float sparks = 0.0;
        for (int i=0; i<4; i++) {
            float seed = phase + float(i)*3.79;
            float lift = fract(t*(.108 + .018*sin(seed))+seed);
            float drift = .123*sin(seed*4.2)+lift*.115*sin(5.*lift+seed);
            vec2 d = uv - vec2(drift,.01-.81*lift);
            sparks += (1.0-smoothstep(.002,.014,length(d*vec2(1.,.54))))*sin(3.14159*lift);
        }
        ALBEDO = mix(hue,vec3(1.,.76,.27),sparks);
        ALPHA = .47*halo*pulse + .91*sparks;
    } else {
        float h = clamp((.73-uv.y)*.59,0.,1.);
        float sway = .22*sin(7.*h-t) + .086*sin(11.*h-t*1.7);
        float x = uv.x + h*sway;
        float width = .65*(1.-h) * (1.+.13*sin(14.*h-t*2.));
        float tongue = 1.0-smoothstep(.16,.97,abs(x)/max(.012,width));
        float offshoot = 1.-smoothstep(.01,.21,abs(x-.34+.11*sin(t-h*8.)));
        float curl = 1.-smoothstep(.02,.22,abs(x+.38+.094*cos(h*7.-t)));
        float edge = max(tongue,max(offshoot*(1.-smoothstep(.22,.70,h)),curl*(1.-smoothstep(.16,.51,h))));
        float heat = edge*(1.-smoothstep(.22,.98,h+.04*sin(t*1.4)));
        vec3 fire = mix(hue,vec3(1.,.67,.13),smoothstep(.15,.68,heat));
        ALBEDO = mix(fire,vec3(1.,.96,.65),smoothstep(.75,.99,heat));
        ALPHA = min(1.,heat*1.44)*smoothstep(.0,.19,h)*pulse;
    }
}

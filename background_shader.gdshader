shader_type canvas_item;

uniform float time : hint_range(0.0, 100.0) = 0.0;
uniform vec2 resolution = vec2(1920.0, 1080.0);
uniform sampler2D audio_spectrum : hint_default_black;
uniform float void_intensity : hint_range(0.0, 1.0) = 0.3;
uniform float spiral_speed : hint_range(0.0, 2.0) = 0.5;

const float FREQ_RANGE = 64.0;


// Simple noise for void distortion
float hash(float n) {
    return fract(sin(n) * 43758.5453123);
}

float noise(vec2 p) {
    vec2 ip = floor(p);
    vec2 u = fract(p);
    u = u * u * (3.0 - 2.0 * u);
    
    float res = mix(
        mix(hash(ip.x + ip.y * 57.0), hash(ip.x + 1.0 + ip.y * 57.0), u.x),
        mix(hash(ip.x + (ip.y + 1.0) * 57.0), hash(ip.x + 1.0 + (ip.y + 1.0) * 57.0), u.x), u.y);
    return res;
}

// Convert HSV to RGB
vec3 hsv2rgb(vec3 c) {
    vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
    vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
    return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

float getfrequency(float x) {
    // Add bounds checking and validation for audio spectrum access
    float freq_index = clamp(floor(x * FREQ_RANGE + 1.0) / FREQ_RANGE, 0.0, 1.0);
    float freq_value = texture(audio_spectrum, vec2(freq_index, 0.25)).x;
    
    // Validate the frequency value and clamp to reasonable range
    if (isnan(freq_value) || isinf(freq_value)) {
        freq_value = 0.0;
    }
    
    return clamp(freq_value, 0.0, 2.0);
}

// Create black hole event horizon
vec3 createEventHorizon(vec2 uv, out float black_hole_mask) {
    float dist = length(uv);
    float event_horizon_radius = 0.25; // Bigger black hole
    
    // Create perfect black circle with soft edge
    black_hole_mask = smoothstep(event_horizon_radius - 0.02, event_horizon_radius + 0.01, dist);
    
    return vec3(0.0); // Pure black
}

// Create accretion disk around black hole
vec3 createAccretionDisk(vec2 uv, float black_hole_mask) {
    vec3 disk = vec3(0.0);
    
    float dist = length(uv);
    float angle = atan(uv.y, uv.x);
    
    // Accretion disk boundaries
    float inner_radius = 0.25; // Match new event horizon
    float outer_radius = 1.2;
    
    // Only render outside the event horizon
    if(dist > inner_radius && dist < outer_radius) {
        // Create smooth swirling motion with noise
        float noise_factor = noise(uv * 3.0 + time * 0.1) * 0.5 + 0.5;
        float swirl_angle = angle + log(dist) * 2.0 - time * spiral_speed;
        
        // Smooth disk intensity with natural falloff
        float distance_factor = (dist - inner_radius) / (outer_radius - inner_radius);
        float disk_intensity = exp(-distance_factor * 3.0) * (1.0 - distance_factor);
        
        // Smooth turbulent structure using multiple noise octaves
        float turbulence1 = sin(swirl_angle * 4.0 + noise_factor * PI) * 0.4 + 0.6;
        float turbulence2 = sin(swirl_angle * 2.0 + time * 0.5) * 0.2 + 0.8;
        float turbulence = turbulence1 * turbulence2;
        
        // Additional noise for organic variation
        float organic_variation = noise(uv * 8.0 + time * 0.05) * 0.3 + 0.7;
        turbulence *= organic_variation;
        
        // Audio reactivity affects disk brightness
        float freq_sample = getfrequency(distance_factor);
        disk_intensity *= (freq_sample * 1.5 + 0.4);
        
        // Smooth color gradient from hot center to cooler outer regions
        float temp_factor = pow(1.0 - distance_factor, 1.5);
        
        // Hot colors: white-blue near center, orange-red at edges
        vec3 hot_color = mix(
            hsv2rgb(vec3(0.08, 0.9, 0.6)), // Orange-red
            hsv2rgb(vec3(0.55, 0.4, 1.0)), // Hot white-blue
            temp_factor
        );
        
        // Natural fading at edges
        float edge_fade = smoothstep(outer_radius - 0.2, outer_radius, dist);
        disk_intensity *= (1.0 - edge_fade);
        
        disk += hot_color * disk_intensity * turbulence * void_intensity * 1.5 * black_hole_mask;
    }
    
    return disk;
}

// Create bright accretion ring
vec3 createAccretionRing(vec2 uv, float black_hole_mask) {
    float dist = length(uv);
    float ring_radius = 0.28; // Adjust for bigger black hole
    float ring_width = 0.04;
    
    // Bright ring just outside event horizon with smooth falloff
    float ring_distance = abs(dist - ring_radius);
    float ring_intensity = exp(-ring_distance / ring_width * 4.0);
    
    // Add subtle variation
    float angle = atan(uv.y, uv.x);
    float ring_variation = sin(angle * 3.0 + time * spiral_speed) * 0.2 + 0.8;
    ring_intensity *= ring_variation;
    
    // Audio reactivity
    float avg_freq = (getfrequency(0.2) + getfrequency(0.5) + getfrequency(0.8)) / 3.0;
    ring_intensity *= (avg_freq * 1.2 + 0.6);
    
    // Bright white-blue ring
    vec3 ring_color = hsv2rgb(vec3(0.58, 0.3, 1.2));
    
    return ring_color * ring_intensity * void_intensity * 1.2 * black_hole_mask;
}

// Create energy jets from black hole poles
vec3 createEnergyJets(vec2 uv, float black_hole_mask) {
    vec3 jets = vec3(0.0);
    
    // Vertical jets
    float jet_width = 0.05;
    float jet_intensity = 1.0 / (abs(uv.x) + jet_width);
    
    // Jet length and intensity
    float vertical_dist = abs(uv.y);
    jet_intensity *= exp(-vertical_dist * 2.0);
    
    // Audio modulation
    float freq_mod = getfrequency(0.1);
    jet_intensity *= (freq_mod * 1.5 + 0.2);
    
    // Bright blue-white jets
    vec3 jet_color = hsv2rgb(vec3(0.6, 0.5, 1.2));
    
    jets += jet_color * jet_intensity * void_intensity * 0.8 * black_hole_mask;
    
    return jets;
}

// Create flowing void wisps
vec3 createVoidWisps(vec2 uv) {
    vec3 wisps = vec3(0.0);
    
    for(float i = 0.0; i < 8.0; i++) {
        // Wisp motion
        float wisp_time = time * 0.2 + i * 0.5;
        float wisp_angle = i * PI * 0.25 + wisp_time;
        float wisp_radius = 0.8 + sin(wisp_time) * 0.3;
        
        vec2 wisp_pos = vec2(cos(wisp_angle), sin(wisp_angle)) * wisp_radius;
        
        float wisp_dist = length(uv - wisp_pos);
        float wisp_size = 0.1 + sin(wisp_time * 2.0) * 0.05;
        
        // Wisp intensity
        float wisp_intensity = exp(-wisp_dist / wisp_size) * 0.05;
        
        // Audio modulation
        float freq_mod = getfrequency(i / 8.0);
        wisp_intensity *= (freq_mod + 0.2);
        
        // Void wisp color
        vec3 wisp_color = hsv2rgb(vec3(0.78 + sin(wisp_time + i) * 0.03, 0.7, 0.3));
        
        wisps += wisp_color * wisp_intensity * void_intensity * 1.5;
    }
    
    return wisps;
}

// Fractal galaxy background functions with numerical stability
float field(in vec3 p, float s) {
    // Use modulo to keep time values manageable and prevent precision issues
    float stable_time = mod(time, 100.0);
    float strength = 7.0 + 0.03 * log(1e-6 + fract(sin(stable_time) * 4373.11));
    float accum = s / 4.0;
    float prev = 0.0;
    float tw = 0.0;
    
    for (int i = 0; i < 26; ++i) {
        float mag = dot(p, p);
        
        // Add numerical stability checks
        if (mag < 1e-6) {
            mag = 1e-6;  // Prevent division by zero
        }
        
        p = abs(p) / mag + vec3(-0.5, -0.4, -1.5);
        
        // Clamp p to prevent extreme values
        p = clamp(p, vec3(-10.0), vec3(10.0));
        
        float w = exp(-float(i) / 7.0);
        
        // Add stability check for the exponential calculation
        float exp_arg = -strength * pow(clamp(abs(mag - prev), 0.0, 10.0), 2.2);
        exp_arg = clamp(exp_arg, -50.0, 50.0);  // Prevent extreme exponentials
        
        accum += w * exp(exp_arg);
        tw += w;
        prev = mag;
    }
    
    // Add safety check for division
    if (tw < 1e-6) {
        tw = 1e-6;
    }
    
    return clamp(max(0.0, 5.0 * accum / tw - 0.7), 0.0, 2.0);
}

// Less iterations for second layer with numerical stability
float field2(in vec3 p, float s) {
    // Use modulo to keep time values manageable
    float stable_time = mod(time, 100.0);
    float strength = 7.0 + 0.03 * log(1e-6 + fract(sin(stable_time) * 4373.11));
    float accum = s / 4.0;
    float prev = 0.0;
    float tw = 0.0;
    
    for (int i = 0; i < 18; ++i) {
        float mag = dot(p, p);
        
        // Add numerical stability checks
        if (mag < 1e-6) {
            mag = 1e-6;
        }
        
        p = abs(p) / mag + vec3(-0.5, -0.4, -1.5);
        
        // Clamp p to prevent extreme values
        p = clamp(p, vec3(-10.0), vec3(10.0));
        
        float w = exp(-float(i) / 7.0);
        
        // Add stability check for the exponential calculation
        float exp_arg = -strength * pow(clamp(abs(mag - prev), 0.0, 10.0), 2.2);
        exp_arg = clamp(exp_arg, -50.0, 50.0);
        
        accum += w * exp(exp_arg);
        tw += w;
        prev = mag;
    }
    
    // Add safety check for division
    if (tw < 1e-6) {
        tw = 1e-6;
    }
    
    return clamp(max(0.0, 5.0 * accum / tw - 0.7), 0.0, 2.0);
}

vec3 nrand3(vec2 co) {
    vec3 a = fract(cos(co.x * 8.3e-3 + co.y) * vec3(1.3e5, 4.7e5, 2.9e5));
    vec3 b = fract(sin(co.x * 0.3e-3 + co.y) * vec3(8.1e5, 1.0e5, 0.1e5));
    vec3 c = mix(a, b, 0.5);
    return c;
}

// Create fractal galaxy background with enhanced stability
vec3 createFractalGalaxy(vec2 uv) {
    // Stronger edge fading to prevent white borders
    float edge_dist = max(abs(uv.x), abs(uv.y));
    float edge_fade = smoothstep(0.8, 1.5, edge_dist);
    
    // Ensure resolution values are valid
    vec2 safe_resolution = max(resolution, vec2(1.0, 1.0));
    vec2 uvs = uv * safe_resolution.xy / max(safe_resolution.x, safe_resolution.y);
    
    // Use modular time to prevent precision issues
    float stable_time = mod(time, 1000.0);
    
    vec3 p = vec3(uvs / 6.0, 0) + vec3(1.0, -1.3, 0.0);
    p += 0.1 * vec3(sin(stable_time / 16.0), sin(stable_time / 12.0), sin(stable_time / 128.0));
    
    // Get audio frequencies with validation
    float freqs[4];
    freqs[0] = clamp(getfrequency(0.01), 0.0, 1.0);
    freqs[1] = clamp(getfrequency(0.07), 0.0, 1.0);
    freqs[2] = clamp(getfrequency(0.15), 0.0, 1.0);
    freqs[3] = clamp(getfrequency(0.30), 0.0, 1.0);
    
    float t = field(p, freqs[2]);
    
    // Improved vignette with stronger edge control
    float v = 1.0 - edge_fade;
    float exp_x = clamp((abs(uv.x) - 0.8) * 4.0, -10.0, 10.0);
    float exp_y = clamp((abs(uv.y) - 0.8) * 4.0, -10.0, 10.0);
    v *= (1.0 - exp(exp_x)) * (1.0 - exp(exp_y));
    v = clamp(v, 0.0, 1.0);
    
    // Second Layer with reduced scale and stability
    float scale_factor = 6.0 + sin(stable_time * 0.11) * 0.1 + 0.1 + sin(stable_time * 0.15) * 0.15 + 0.2;
    scale_factor = clamp(scale_factor, 5.0, 8.0);  // Prevent extreme scaling
    
    vec3 p2 = vec3(uvs / scale_factor, 1.5) + vec3(2.0, -1.3, -1.0);
    p2 += 0.15 * vec3(sin(stable_time / 16.0), sin(stable_time / 12.0), sin(stable_time / 128.0));
    float t2 = field2(p2, freqs[3]);
    
    // Clamp fractal values to prevent extreme brightness
    t = clamp(t, 0.0, 1.0);
    t2 = clamp(t2, 0.0, 1.0);
    
    vec3 c2 = mix(0.2, 0.6, v) * vec3(0.8 * t2 * t2 * t2, 1.0 * t2 * t2, t2 * freqs[0] * 0.5);
    c2 = clamp(c2, vec3(0.0), vec3(1.0));
    
    // Reduced star intensity and better edge handling with stability
    vec2 seed = p.xy * 1.5;
    seed = floor(clamp(seed * safe_resolution.x * 0.5, vec2(-1000.0), vec2(1000.0)));
    vec3 rnd = nrand3(seed);
    rnd = clamp(rnd, vec3(0.0), vec3(1.0));  // Ensure random values are valid
    vec3 starcolor = vec3(pow(rnd.y, 20.0)) * v;
    
    // Second star layer
    vec2 seed2 = p2.xy * 1.5;
    seed2 = floor(clamp(seed2 * safe_resolution.x * 0.5, vec2(-1000.0), vec2(1000.0)));
    vec3 rnd2 = nrand3(seed2);
    rnd2 = clamp(rnd2, vec3(0.0), vec3(1.0));
    starcolor += vec3(pow(rnd2.y, 50.0)) * v;
    
    // Ensure starcolor is valid
    starcolor = clamp(starcolor, vec3(0.0), vec3(1.0));
    
    // Combine fractal galaxy layers with better intensity control
    vec3 galaxy = mix(0.0, 0.4, v) * vec3(0.8 * freqs[2] * t * t * t, 0.6 * freqs[1] * t * t, freqs[3] * t * 0.5) + c2 + starcolor;
    
    // Strong edge fading and intensity reduction
    galaxy *= (1.0 - edge_fade);
    galaxy = clamp(galaxy, vec3(0.0), vec3(0.5)); // Hard clamp to prevent white values
    
    // Make it much more subtle so it doesn't overpower the black hole
    return galaxy * 0.08 * clamp(void_intensity, 0.0, 1.0);
}

// Create void distortion field
vec3 createVoidDistortion(vec2 uv) {
    // Subtle noise-based distortion
    vec2 distorted_uv = uv + noise(uv * 5.0 + time * 0.05) * 0.02;
    
    float dist = length(distorted_uv);
    float distortion_intensity = exp(-dist * 2.0) * 0.03;
    
    // Purple distortion field
    vec3 distortion_color = hsv2rgb(vec3(0.77, 0.5, 0.1));
    
    return distortion_color * distortion_intensity * void_intensity * 0.5;
}

void fragment() {
    vec2 fragPos = SCREEN_UV;
    fragPos = (fragPos - 0.5) * 3.0;
    fragPos.x *= resolution.x / resolution.y;
    
    // Darker space background
    vec3 color = vec3(0.005, 0.002, 0.01);
    
    // Add fractal galaxy background
    color += createFractalGalaxy(fragPos);
    
    // Add subtle background distortion field
    color += createVoidDistortion(fragPos);
    
    // Add distant floating wisps in background
    color += createVoidWisps(fragPos);
    
    // Create black hole with mask for other effects
    float black_hole_mask;
    color += createEventHorizon(fragPos, black_hole_mask);
    
    // Add accretion disk (swirling matter around black hole)
    color += createAccretionDisk(fragPos, black_hole_mask);
    
    // Add bright accretion ring just outside event horizon
    color += createAccretionRing(fragPos, black_hole_mask);
    
    // Add energy jets from black hole poles
    color += createEnergyJets(fragPos, black_hole_mask);
    
    // Apply gravitational lensing effect around black hole
    float dist_to_center = length(fragPos);
    if(dist_to_center > 0.25 && dist_to_center < 0.6) {
        // Slight color distortion near event horizon
        float lensing_factor = 1.0 / (dist_to_center + 0.1);
        color.rb += lensing_factor * 0.015 * void_intensity;
    }
    
    // Stronger vignette to enhance deep space feeling and add darkness
    float vignette = 1.0 - length(fragPos * 0.35);
    vignette = smoothstep(0.0, 0.8, vignette);
    color *= vignette;
    
    // Final color adjustment - brighter for shiny aesthetic
    color *= 1.2;
    
    COLOR = vec4(color, 1.0);
}

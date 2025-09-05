extends Control

@onready var color_rect = $ColorRect
@onready var mystical_audio_player = $MysticalAudioPlayer
var shader_material: ShaderMaterial
var audio_spectrum_texture: ImageTexture
var spectrum_analyzer: AudioEffectSpectrumAnalyzer
var audio_bus_index: int

# Mystical audio generation variables
var audio_stream_generator: AudioStreamGenerator
var playback: AudioStreamGeneratorPlayback
var mystical_time: float = 0.0
var base_frequencies: Array[float] = [110.0, 165.0, 220.0, 330.0, 440.0]  # Mystical chord frequencies
var current_phase: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]

# Transition variables for smooth state changes
var target_frequencies: Array[float] = []
var current_frequencies: Array[float] = []
var frequency_transition_time: float = 0.0
var frequency_transition_duration: float = 3.0  # 3 seconds to transition
var is_transitioning: bool = false

# Visual transition variables
var target_void_intensity: float = 0.3
var target_spiral_speed: float = 0.5
var current_void_intensity: float = 0.3
var current_spiral_speed: float = 0.5

func _ready():
	# Get the shader material
	shader_material = color_rect.material as ShaderMaterial
	
	# Set up audio spectrum analysis
	setup_audio_spectrum()
	
	# Create a texture for the audio spectrum
	create_spectrum_texture()
	
	# Update the resolution based on the viewport size
	update_resolution()
	
	# Set up mystical background audio
	setup_mystical_audio()

func setup_audio_spectrum():
	# Add spectrum analyzer to the master bus
	audio_bus_index = AudioServer.get_bus_index("Master")
	
	# Check if spectrum analyzer already exists
	var effect_count = AudioServer.get_bus_effect_count(audio_bus_index)
	var analyzer_found = false
	
	for i in range(effect_count):
		var effect = AudioServer.get_bus_effect(audio_bus_index, i)
		if effect is AudioEffectSpectrumAnalyzer:
			spectrum_analyzer = effect
			analyzer_found = true
			break
	
	# If no analyzer found, create one
	if not analyzer_found:
		spectrum_analyzer = AudioEffectSpectrumAnalyzer.new()
		spectrum_analyzer.buffer_length = 2.0  # 2 seconds buffer
		spectrum_analyzer.tap_back_pos = 0.01  # Small delay for better analysis
		AudioServer.add_bus_effect(audio_bus_index, spectrum_analyzer)

func create_spectrum_texture():
	# Create a 256x1 texture for the spectrum data
	var image = Image.create(256, 1, false, Image.FORMAT_RF)
	audio_spectrum_texture = ImageTexture.create_from_image(image)
	
	# Set the texture in the shader
	shader_material.set_shader_parameter("audio_spectrum", audio_spectrum_texture)

func update_resolution():
	var viewport_size = get_viewport().get_visible_rect().size
	shader_material.set_shader_parameter("resolution", viewport_size)

func _process(delta):
	# Update time parameter with modulo to prevent precision issues
	var current_time = shader_material.get_shader_parameter("time")
	if current_time == null:
		current_time = 0.0
	
	var new_time = current_time + delta
	# Reset time periodically to prevent floating point precision loss
	if new_time > 10000.0:
		new_time = fmod(new_time, 1000.0)
	
	shader_material.set_shader_parameter("time", new_time)
	
	# Generate mystical audio
	generate_mystical_audio(delta)
	
	# Update audio spectrum
	update_audio_spectrum()

func update_audio_spectrum():
	if not spectrum_analyzer:
		# Create fallback spectrum data if no audio
		create_fallback_spectrum()
		return
	
	# Get spectrum data from the analyzer
	var spectrum_data = PackedFloat32Array()
	spectrum_data.resize(256)
	
	# Sample frequency bins - using simpler approach
	var nyquist = 22050.0  # Half of 44.1kHz sample rate
	for i in range(256):
		var freq = (float(i) / 256.0) * nyquist
		var magnitude: Vector2 = Vector2.ZERO
		
		# Try to get magnitude, with more robust error handling
		if spectrum_analyzer.has_method("get_magnitude_for_frequency_range"):
			magnitude = spectrum_analyzer.get_magnitude_for_frequency_range(freq, freq + (nyquist/256.0))
			# Ensure magnitude is valid
			if is_nan(magnitude.x) or is_nan(magnitude.y) or is_inf(magnitude.x) or is_inf(magnitude.y):
				magnitude = Vector2.ZERO
		
		# Calculate spectrum value with much gentler amplification and smoothing
		var raw_value = magnitude.length()
		# Apply gentle amplification and ensure smooth values
		spectrum_data[i] = clamp(raw_value * 5.0, 0.0, 0.8)  # Much gentler amplification
	
	# Create image from spectrum data with additional validation
	var image = Image.create(256, 1, false, Image.FORMAT_RF)
	
	for i in range(256):
		var value = clamp(spectrum_data[i], 0.0, 0.8)  # Ensure no extreme values
		# Additional check for valid values
		if is_nan(value) or is_inf(value):
			value = 0.0
		image.set_pixel(i, 0, Color(value, 0, 0, 1))
	
	# Update texture
	audio_spectrum_texture.update(image)

func create_fallback_spectrum():
	# Create smooth animated fallback spectrum when no audio is playing
	var image = Image.create(256, 1, false, Image.FORMAT_RF)
	
	# Use smooth time progression instead of system time to avoid jumps
	var current_time = shader_material.get_shader_parameter("time")
	if current_time == null:
		current_time = 0.0
	
	for i in range(256):
		# Create smoother animated frequency data
		var freq = float(i) / 256.0
		var wave1 = sin(freq * 15.0 + current_time * 0.8) * 0.15
		var wave2 = sin(freq * 25.0 + current_time * 1.2) * 0.1
		var wave3 = sin(freq * 8.0 + current_time * 0.5) * 0.05
		# Much gentler fallback spectrum to avoid overwhelming the shader
		var value = clamp((wave1 + wave2 + wave3) * 0.3 + 0.2, 0.0, 0.4)
		
		# Additional validation
		if is_nan(value) or is_inf(value):
			value = 0.2
		
		image.set_pixel(i, 0, Color(value, 0, 0, 1))
	
	# Update texture
	audio_spectrum_texture.update(image)

func setup_mystical_audio():
	# Create audio stream generator for procedural mystical sounds
	audio_stream_generator = AudioStreamGenerator.new()
	audio_stream_generator.mix_rate = 44100
	audio_stream_generator.buffer_length = 0.1
	
	# Set the stream to the audio player
	mystical_audio_player.stream = audio_stream_generator
	mystical_audio_player.play()
	
	# Get the playback instance
	playback = mystical_audio_player.get_stream_playback()
	
	# Use more mystical and beautiful frequencies - Sacred frequencies and perfect intervals
	base_frequencies.clear()
	base_frequencies.append_array([
		174.0,  # Solfeggio frequency for pain relief and security
		216.0,  # Sacred frequency (432Hz / 2)
		285.0,  # Solfeggio frequency for cellular healing 
		396.0,  # Solfeggio frequency for liberation from fear
		528.0,  # Solfeggio frequency for transformation and DNA repair
		639.0   # Solfeggio frequency for harmony and relationships
	])
	
	# Initialize phase arrays and transition arrays
	current_phase.resize(base_frequencies.size())
	current_frequencies.resize(base_frequencies.size())
	target_frequencies.resize(base_frequencies.size())
	
	for i in range(current_phase.size()):
		current_phase[i] = randf() * TAU  # Random starting phases
		current_frequencies[i] = base_frequencies[i]  # Initialize current frequencies
		target_frequencies[i] = base_frequencies[i]   # Initialize target frequencies

func generate_mystical_audio(delta: float):
	if not playback:
		return
	
	mystical_time += delta
	
	# Handle frequency transitions
	if is_transitioning:
		frequency_transition_time += delta
		var transition_progress = frequency_transition_time / frequency_transition_duration
		
		if transition_progress >= 1.0:
			# Transition complete
			is_transitioning = false
			frequency_transition_time = 0.0
			for i in range(current_frequencies.size()):
				current_frequencies[i] = target_frequencies[i]
		else:
			# Smooth transition using easing
			var ease_progress = ease_in_out(transition_progress)
			for i in range(current_frequencies.size()):
				current_frequencies[i] = lerp(current_frequencies[i], target_frequencies[i], ease_progress * 0.1)
	
	# Handle visual transitions
	current_void_intensity = lerp(current_void_intensity, target_void_intensity, delta * 0.5)
	current_spiral_speed = lerp(current_spiral_speed, target_spiral_speed, delta * 0.5)
	
	# Update shader parameters smoothly
	if shader_material:
		shader_material.set_shader_parameter("void_intensity", current_void_intensity)
		shader_material.set_shader_parameter("spiral_speed", current_spiral_speed)
	
	# Calculate how many frames we need to generate
	var frames_available = playback.get_frames_available()
	if frames_available <= 0:
		return
	
	# Limit frames to avoid overload
	frames_available = min(frames_available, 1024)
	
	# Generate audio frames
	var frames = PackedVector2Array()
	frames.resize(frames_available)
	
	for i in range(frames_available):
		var sample_time = mystical_time + (float(i) / 44100.0)
		var left_sample = 0.0
		var right_sample = 0.0
		
		# Generate mystical harmonics using smoothly transitioning frequencies
		for freq_idx in range(current_frequencies.size()):
			var base_freq = current_frequencies[freq_idx]
			
			# Create slowly evolving frequencies for mystical effect
			var freq_modulation = sin(sample_time * 0.1 + freq_idx) * 0.2  # Reduced modulation for smoother sound
			var current_freq = base_freq * (1.0 + freq_modulation)
			
			# Phase increment
			var phase_increment = (current_freq * TAU) / 44100.0
			current_phase[freq_idx] += phase_increment
			
			# Wrap phase to avoid overflow
			if current_phase[freq_idx] > TAU:
				current_phase[freq_idx] -= TAU
			
			# Generate mystical waveform (combination of sine and filtered noise)
			var amplitude = 0.12 / current_frequencies.size()  # Normalize by number of frequencies
			
			# Create evolving amplitude modulation with smoother transitions
			var amp_mod = (sin(sample_time * 0.03 + freq_idx * 1.2) + 1.0) * 0.5  # Slower modulation
			amplitude *= amp_mod * 0.6 + 0.4  # Keep more base volume
			
			# Generate the wave with harmonic content
			var wave = sin(current_phase[freq_idx])
			wave += sin(current_phase[freq_idx] * 2.0) * 0.3  # Second harmonic
			wave += sin(current_phase[freq_idx] * 3.0) * 0.15  # Third harmonic
			
			# Add subtle noise for texture
			wave += (randf() - 0.5) * 0.03  # Reduced noise for smoother sound
			
			# Apply low-pass filtering effect for mystical quality
			wave *= amplitude
			
			# Pan slightly for stereo effect with smooth transition
			var pan = sin(sample_time * 0.02 + freq_idx) * 0.2  # Slower, smoother panning
			left_sample += wave * (1.0 - pan * 0.5)
			right_sample += wave * (1.0 + pan * 0.5)
		
		# Apply global volume envelope and effects with smoother transitions
		var global_volume = (sin(sample_time * 0.06) + 1.0) * 0.5 * 0.3 + 0.7  # Smoother volume changes
		left_sample *= global_volume
		right_sample *= global_volume
		
		# Soft clip to prevent distortion
		left_sample = tanh(left_sample * 0.7)
		right_sample = tanh(right_sample * 0.7)
		
		# Store in frames array as Vector2 (left, right)
		frames[i] = Vector2(left_sample, right_sample)
	
	# Push frames to audio buffer
	playback.push_buffer(frames)

func ease_in_out(t: float) -> float:
	# Smooth easing function for transitions
	return t * t * (3.0 - 2.0 * t)

func randomize_mystical_audio():
	# Start smooth transition to new mystical state
	mystical_time += randf() * 2.0  # Smaller time jump for smoother transition
	
	# Set new target frequencies for smooth transition
	for i in range(target_frequencies.size()):
		# Choose from mystical frequency ratios for beautiful harmonies
		var frequency_options = [
			174.0, 216.0, 285.0, 396.0, 528.0, 639.0,  # Solfeggio frequencies
			432.0, 528.0, 741.0, 852.0, 963.0,          # More Solfeggio frequencies
			256.0, 288.0, 324.0, 384.0, 432.0           # Perfect interval frequencies
		]
		target_frequencies[i] = frequency_options[randi() % frequency_options.size()]
		
		# Add slight variation for richness
		target_frequencies[i] *= 0.9 + randf() * 0.2
	
	# Set new target visual parameters for smooth transition
	target_void_intensity = 0.15 + randf() * 0.6   # Range from 0.15 to 0.75
	target_spiral_speed = 0.2 + randf() * 0.8       # Range from 0.2 to 1.0
	
	# Start the transition
	is_transitioning = true
	frequency_transition_time = 0.0
	
	# Create a subtle phase shift to add movement without clicks
	for i in range(current_phase.size()):
		current_phase[i] += randf() * 0.5  # Small phase adjustment

func _on_resized():
	if shader_material:
		update_resolution()

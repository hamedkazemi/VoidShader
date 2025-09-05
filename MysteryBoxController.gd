extends Control

# UI References
@onready var mystery_button = $MysteryButton

# Audio References
@onready var audio_context = $AudioContext
@onready var tick_player = $AudioContext/TickPlayer
@onready var ding_player = $AudioContext/DingPlayer
@onready var background_controller = $Background

# State
var is_button_disabled: bool = false

func _ready():
	# Setup audio
	setup_audio()
	
	# Connect button
	mystery_button.pressed.connect(_on_mystery_button_pressed)

func _input(event):
	# Handle ESC key to exit
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			get_tree().quit()

func setup_audio():
	# Setup tick sound generator
	var tick_stream = AudioStreamGenerator.new()
	tick_stream.mix_rate = 44100
	tick_stream.buffer_length = 0.1
	tick_player.stream = tick_stream
	
	# Setup ding sound generator
	var ding_stream = AudioStreamGenerator.new()
	ding_stream.mix_rate = 44100
	ding_stream.buffer_length = 0.1
	ding_player.stream = ding_stream

func _on_mystery_button_pressed():
	if is_button_disabled:
		return
	
	# Trigger audio effects
	play_big_ding()
	randomize_background_audio()
	
	# Brief disable to prevent rapid clicking
	is_button_disabled = true
	mystery_button.disabled = true
	
	# Re-enable after short delay
	await get_tree().create_timer(0.5).timeout
	is_button_disabled = false
	mystery_button.disabled = false

func play_big_ding():
	# Generate a beautiful mystical temple bell sound
	if not ding_player.stream:
		return
	
	# Start playing first to activate the player
	ding_player.play()
	await get_tree().process_frame
	
	# Now get the stream playback
	var playback = ding_player.get_stream_playback()
	if not playback:
		return
	
	# Generate mystical bell sound frames (longer, more complex)
	var frames_to_generate = 44100 * 4  # 4 seconds for full resonance
	var frames = PackedVector2Array()
	frames.resize(frames_to_generate)
	
	# Use mystical frequency ratios based on sacred geometry and musical harmony
	var fundamental = 216.0 + randf() * 200.0  # Around 216Hz (sacred frequency)
	var golden_ratio = 1.618033988749  # Golden ratio for mystical harmonics
	var volume = 0.25
	
	for i in range(frames_to_generate):
		var t = float(i) / 44100.0
		
		# Create complex temple bell harmonics with mystical ratios
		var wave = 0.0
		
		# Fundamental frequency with slow attack and very long decay
		wave += sin(t * fundamental * TAU) * (1.0 - exp(-t * 0.5)) * exp(-t * 0.8)
		
		# Golden ratio harmonic for mystical properties
		wave += sin(t * fundamental * golden_ratio * TAU) * 0.7 * (1.0 - exp(-t * 1.0)) * exp(-t * 1.2)
		
		# Perfect fifth for ethereal quality
		wave += sin(t * fundamental * 1.5 * TAU) * 0.5 * (1.0 - exp(-t * 0.8)) * exp(-t * 1.0)
		
		# Octave harmonic
		wave += sin(t * fundamental * 2.0 * TAU) * 0.4 * (1.0 - exp(-t * 1.2)) * exp(-t * 1.5)
		
		# Major third for warmth
		wave += sin(t * fundamental * 1.25 * TAU) * 0.3 * (1.0 - exp(-t * 1.0)) * exp(-t * 1.3)
		
		# Sub harmonics for mystical depth and resonance
		wave += sin(t * fundamental * 0.5 * TAU) * 0.6 * exp(-t * 0.3)
		wave += sin(t * fundamental * 0.25 * TAU) * 0.4 * exp(-t * 0.2)
		
		# Add mystical overtones with frequency modulation
		var fm_mod = sin(t * 2.0 * TAU) * 0.05  # Slow frequency modulation
		wave += sin(t * (fundamental * 3.0 + fm_mod) * TAU) * 0.25 * exp(-t * 2.0)
		
		# Add shimmer with subtle tremolo
		var tremolo = 1.0 + sin(t * 4.0 * TAU) * 0.05 * exp(-t * 0.5)
		wave *= tremolo
		
		# Add mystical chorus effect with multiple detuned voices
		wave += sin(t * (fundamental * 1.003) * TAU) * 0.2 * exp(-t * 1.0)  # Slightly sharp
		wave += sin(t * (fundamental * 0.997) * TAU) * 0.2 * exp(-t * 1.0)  # Slightly flat
		
		# Apply envelope and gentle compression
		wave *= volume
		wave = tanh(wave * 0.8)  # Gentle saturation for warmth
		
		# Create immersive stereo field with slow panning
		var pan = sin(t * 0.3 * TAU) * 0.3  # Very slow panning for mystical effect
		var left = wave * (1.0 - pan * 0.3)
		var right = wave * (1.0 + pan * 0.3)
		
		# Add subtle delay between channels for spaciousness
		if i > 441:  # 0.01 second delay
			left += frames[i - 441].x * 0.15
		if i > 882:  # 0.02 second delay
			right += frames[i - 882].y * 0.12
		
		frames[i] = Vector2(left, right)
	
	if playback.get_frames_available() >= frames_to_generate:
		playback.push_buffer(frames)

func randomize_background_audio():
	# Tell the background controller to randomize its audio
	if background_controller and background_controller.has_method("randomize_mystical_audio"):
		background_controller.randomize_mystical_audio()

class_name ActionAudio
extends RefCounted
static func make(kind: String) -> AudioStreamWAV:
	var sample_rate := 22050
	var duration := 0.55 if kind == "eat_complete" else (0.24 if kind in ["eat","bandage"] else 0.3)
	var count := int(sample_rate * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 143
	var filtered := 0.0
	var phase := 0.0
	for i in count:
		var t := float(i) / sample_rate
		var u := float(i) / count
		var envelope := sin(PI*u) * (1-u)
		var frequency := lerpf(380, 720, u) if kind == "scope_open" else lerpf(680, 260, u)
		var value := sin(TAU*frequency*t)*0.3 + rng.randf_range(-1,1)*0.12
		if kind in ["eat", "eat_complete"]:
			# Soft, low-passed chewing pulses, then a short voiced completion burp.
			filtered = lerpf(filtered, rng.randf_range(-1,1), 0.16)
			var chew := pow(sin(PI*u),2.0) if kind == "eat" else 0.0
			value = filtered * chew * 0.65
			if kind == "eat_complete":
				var b := u
				phase += TAU * (lerpf(165.0,65.0,b)+sin(b*TAU*3.0)*15.0) / sample_rate
				value += (sin(phase)+0.3*sin(phase*2.0)+0.12*sin(phase*3.0)) * sin(PI*b) * 0.38
			envelope = smoothstep(0.0,0.015,t) * (1.0-smoothstep(0.94,1.0,u))
		if kind == "bandage":
			filtered = lerpf(filtered,rng.randf_range(-1,1),0.35)
			value = filtered * 0.45
		elif kind == "heal":
			value = (sin(TAU*660*t)+sin(TAU*880*t)*0.5)*0.3
		if kind in ["chop","tree_fall","axe_swing"]:
			filtered = lerpf(filtered,rng.randf_range(-1,1),0.35)
			if kind == "axe_swing": value = filtered*sin(PI*u)*0.45
			else:
				value = (sin(TAU*(180.0 if kind=="chop" else 85.0)*t)*0.55+filtered*0.5)*exp(-u*7.0)
				if kind=="tree_fall": value += filtered*pow(1-u,2)*0.65
			envelope = minf(t*500,1.0)
		if kind in ["stone_hit","stone_break"]:
			filtered = lerpf(filtered,rng.randf_range(-1,1),0.7)
			value = (sin(TAU*1230*t)*0.18+sin(TAU*1870*t)*0.13+filtered*0.75)*exp(-u*(12.0 if kind=="stone_hit" else 5.0))
			envelope = minf(t*700,1.0)
		if kind == "torch_light":
			filtered = lerpf(filtered,rng.randf_range(-1,1),0.18)
			value = filtered*0.9 + sin(TAU*120*t)*0.12
		elif kind == "honey_take":
			value = (sin(TAU*660*t)+sin(TAU*990*t)*0.3)*0.22
		elif kind == "insect_sting":
			phase += TAU*lerpf(340,150,u)/sample_rate
			value = (sin(phase)+sin(phase*3)*0.25)*0.3
		elif kind == "net_swish":
			filtered = lerpf(filtered, rng.randf_range(-1, 1), 0.2)
			value = filtered * 0.6
		elif kind == "egg_hatch":
			value = (rng.randf_range(-1, 1) * 0.25 + sin(TAU * 840 * t) * 0.12) * exp(-u * 12.0)
			envelope = minf(t * 500, 1.0)
		elif kind in ["firefly_catch", "turtle_safe"]:
			var note := 880.0 if kind == "firefly_catch" else 660.0
			value = (sin(TAU * note * t) + sin(TAU * note * 1.5 * t) * 0.35) * 0.25
		elif kind == "craft_complete":
			# Two soft workbench taps followed by a short metallic completion note.
			var tap := fposmod(t, 0.11)
			value = (sin(TAU * 210 * tap) * 0.5 + rng.randf_range(-1, 1) * 0.2) * exp(-tap * 90)
			if u > 0.55: value += sin(TAU * 1040 * t) * 0.16 * sin(PI * (u - 0.55) / 0.45)
		elif kind == "gull_shoo":
			phase += TAU * (900 + sin(u * PI) * 500) / sample_rate
			value = (sin(phase) + sin(phase * 2) * 0.2) * 0.22
		elif kind == "sand_sink":
			filtered = lerpf(filtered, rng.randf_range(-1, 1), 0.08)
			value = filtered * 0.8 + sin(TAU * 95 * t) * 0.12
		elif kind == "coconut_impact":
			filtered = lerpf(filtered, rng.randf_range(-1, 1), 0.22)
			value = (sin(TAU * 150 * t) * 0.65 + filtered * 0.4) * exp(-u * 7)
			envelope = minf(t * 500, 1.0)
		elif kind in ["stone_slide", "shrine_open"]:
			filtered = lerpf(filtered, rng.randf_range(-1, 1), 0.12)
			value = filtered * 0.8 + sin(TAU * (75 if kind == "shrine_open" else 140) * t) * 0.2
		elif kind == "compass_found":
			value = (sin(TAU * 740 * t) + sin(TAU * 1110 * t) * 0.3) * 0.25
		elif kind == "pirate_alert":
			value = (sin(TAU * 440 * t) + sin(TAU * 554 * t) * 0.3) * 0.28
		elif kind in ["powder_blast", "cannon_fire", "cannon_hit"]:
			filtered = lerpf(filtered, rng.randf_range(-1, 1), 0.18)
			value = (filtered * 0.7 + sin(TAU * (65 if kind == "cannon_fire" else 95) * t) * 0.4) * exp(-u * 5)
			envelope = minf(t * 500, 1.0)
		elif kind in ["fuse_stamp", "water_impact"]:
			filtered = lerpf(filtered, rng.randf_range(-1, 1), 0.22)
			value = filtered * 0.65 * exp(-u * 3)
		bytes.encode_s16(i*2, int(clampf(value * envelope,-1.0,1.0) * 19000))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = sample_rate
	sound.data = bytes
	return sound

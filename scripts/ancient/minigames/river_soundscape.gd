
extends RefCounted

const RecordGame = preload("res://scripts/ancient/minigames/river_record_game.gd")
const RATE := 22050
const SLOT_SAMPLES := 2 * RATE

static func render(trace: Dictionary, samples: Array[AudioStreamWAV], ambience: AudioStreamWAV) -> AudioStreamWAV:
	var pairs: Array = trace.layered_pairs
	var slots := RecordGame.groups(trace.timeline_order, pairs[0] if not pairs.is_empty() else [])
	var output := PackedByteArray()
	output.resize(slots.size() * SLOT_SAMPLES * 2)
	var ambient := ambience.data
	for col in range(slots.size()):
		var layers := []
		for raw_index in slots[col]:
			var clip: Dictionary = trace.clips[int(raw_index)]
			var source := RecordGame.SOURCE_IDS.find(clip.source_id)
			var bleed: int = int(clip.get("bleed_source", source))
			layers.append({"data": samples[source].data, "bleed": samples[bleed].data,
				"start": roundi(float(clip.get("offset", 0)) * RATE),
				"direct": lerpf(0.37, 0.92, clip.clarity),
				"noise": float(clip.ambient_mix) * 0.52,
				"bleed_gain": float(clip.get("bleed_gain", 0)),
				"drive": 3.5 if clip.clipped else 1.0})
		var mix := 0.79 if layers.size() == 2 else 1.0
		for i in range(SLOT_SAMPLES):
			var sample := 0.0
			for layer in layers:
				var at := (int(layer.start) + i) * 2
				var data: PackedByteArray = layer.data
				var direct: float = float(data.decode_s16(at % data.size())) * layer.drive
				direct = clampf(direct, -16800, 16800) if layer.drive > 1 else direct
				var bleed: PackedByteArray = layer.bleed
				var room := float(ambient.decode_s16((i * 2 + col * 8460) % ambient.size()))
				sample += direct * layer.direct + room * layer.noise + bleed.decode_s16(at % bleed.size()) * layer.bleed_gain
			var fade := minf(1.0, minf(i, SLOT_SAMPLES - 1 - i) / 1120.0)
			output.encode_s16((col * SLOT_SAMPLES + i) * 2, roundi(clampf(sample * mix * fade, -30900, 30900)))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = output
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = output.size() / 2
	return stream

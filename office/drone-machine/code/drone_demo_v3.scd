// =====================================================================
// DRONE SYNTH DEMO v3 — Epic / spacy version
// Adds: sub-bass layer, shimmer reverb, huge GVerb space,
//       sparse random high "accent" tones for a sense of scale.
// =====================================================================

s.boot;

(
SynthDef(\droneEpic, {
	arg
	amp = 0.35,
	freq = 55,
	fadeRate = 0.25,
	spread = 1.0,
	brightness = 0.35,
	drift = 0.02,
	pan = 0,

	// --- NEW "epic" knobs ---
	subAmt = 0.4,        // KNOB: sub-bass layer level (0-1) — weight/scale
	roomSize = 0.85,      // KNOB: reverb size, bigger = more cavernous (0-1)
	shimmer = 0.3,        // KNOB: pitched-up ethereal shimmer amount (0-1)
	accentDensity = 0.08; // KNOB: how often sparse high "epic" accents fire (events/sec)

	var ratios, voices, sig, sub, filtFreq, verbBus, shimmerSig, accent, wet, mixed;

	ratios = [1/1, 5/4, 4/3, 3/2, 5/3, 2/1, 9/4, 5/2, 8/3, 3/1];

	// --- Main fading harmonic layer (same idea as v2) ---
	voices = Array.fill(ratios.size, { |i|
		var ratio, oscFreq, env, driftLfo, tone, fadeSpeed;
		ratio = ratios[i];
		oscFreq = freq * ratio;
		driftLfo = LFNoise2.kr(Rand(0.03, 0.09)).range(-1, 1) * drift;
		oscFreq = oscFreq * (2 ** (driftLfo / 12));
		fadeSpeed = fadeRate * Rand(0.4, 1.6);
		env = LFNoise1.kr(fadeSpeed).range(0, 1).max(0).pow(3);
		tone = SinOsc.ar(oscFreq) * env * (1 / (i + 1)).sqrt;
		tone = tone * (spread > (i / ratios.size));
		tone
	});
	sig = Mix(voices) * 0.5;

	// --- Sub-bass layer: root down 2 octaves, slow independent swell ---
	// This is what adds "scale"/weight — a huge low pedal tone underneath.
	sub = SinOsc.ar(freq / 4) * LFNoise1.kr(0.05).range(0.5, 1).pow(2) * subAmt;

	sig = sig + sub;

	// Slow filter sweep — widened + slowed down for a more dramatic arc.
	filtFreq = (brightness * 5000 + 300) * LFNoise2.kr(0.015).range(0.6, 1.05);
	sig = LPF.ar(sig, filtFreq.clip(80, 10000));

	// --- Sparse "epic" accent events ---
	// Occasional high, reverb-drenched pings from the harmonic series —
	// think distant bell / star-like flicker. Fires randomly per Dust.
	accent = { 
		var trig, accentFreq, accentEnv;
		trig = Dust.kr(accentDensity);
		accentFreq = freq * (ratios ++ [4/1, 5/1, 6/1]).choose;
		accentEnv = EnvGen.kr(Env.perc(0.01, TRand.kr(2.0, 6.0, trig)), trig);
		SinOsc.ar(accentFreq * 2) * accentEnv * 0.15;
	}.value;

	sig = sig + accent;

	sig = Pan2.ar(sig, pan + LFNoise2.kr(0.04).range(-0.3, 0.3));

	// --- Huge reverb space (GVerb = bigger, more diffuse than FreeVerb) ---
	verbBus = Mix(sig) * 0.5; // sum to mono for GVerb input
	wet = GVerb.ar(
		verbBus,
		roomsize: roomSize.linlin(0, 1, 20, 300),
		revtime: roomSize.linlin(0, 1, 3, 18),
		damping: 0.4,
		drylevel: 0,
		earlyreflevel: 0.3,
		taillevel: 0.6,
	);

	// --- Shimmer: pitch-shift the reverb tail up an octave+fifth and
	// feed it back through a touch more reverb for that ethereal glow.
	shimmerSig = PitchShift.ar(wet, 0.2, 2.99, 0.01, 0.02) * shimmer;
	shimmerSig = FreeVerb.ar(shimmerSig, mix: 0.6, room: 0.9);

	mixed = sig + (wet * 0.6) + shimmerSig;

	Out.ar(0, mixed * amp);
}).add;
)

(
~drone = Synth(\droneEpic, [
	\amp, 0.35,
	\freq, 55,
	\fadeRate, 0.25,
	\spread, 1.0,
	\brightness, 0.35,
	\drift, 0.02,
	\subAmt, 0.4,
	\roomSize, 0.85,
	\shimmer, 0.3,
	\accentDensity, 0.08,
]);
)

// --- LIVE CONTROL: the new "epic" knobs ---------------------------------

~drone.set(\subAmt, 0.7);        // huge weighty low end
~drone.set(\subAmt, 0.15);       // light, airy

~drone.set(\roomSize, 1.0);      // vast cathedral/canyon space
~drone.set(\roomSize, 0.4);      // more intimate

~drone.set(\shimmer, 0.6);       // strong ethereal high shimmer
~drone.set(\shimmer, 0.0);       // shimmer off

~drone.set(\accentDensity, 0.2); // more frequent sparkling accents
~drone.set(\accentDensity, 0.0); // accents off entirely

~drone.free;

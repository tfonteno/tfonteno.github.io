// =====================================================================
// DRONE SYNTH DEMO v6 — Vaporwave ambient version
// Built on your current favorite settings, adds:
//  - tape wobble (shared pitch instability, like a cassette)
//  - chorus/ensemble (classic 80s synth pad shimmer)
//  - warm saturation (soft tape-style drive)
//  - noise floor (subtle hiss for lo-fi authenticity)
// All new knobs default LOW/off-ish so you can dial them in gradually.
// =====================================================================

s.boot;

(
SynthDef(\droneVapor, {
	arg
	amp = 0.35,
	freq = 55,
	fadeRate = 0.25,
	spread = 0.75,
	brightness = 0.6,
	microDrift = 0.02,
	subAmt = 0.4,
	roomSize = 0.7,
	shimmer = 0.4,
	accentDensity = 0.08,
	keyChangeRate = 0.005,
	keyChangeGlide = 20,
	rootDriftAmt = 0.2,
	rootDriftRate = 0.001,
	echoTime = 8,
	echoFeedback = 0.5,
	echoAmt = 0.6,

	// --- NEW: vaporwave knobs ---
	wowAmt = 0.08,        // KNOB: tape pitch wobble depth, in semitones (try 0.05-0.4)
	wowRate = 0.25,       // KNOB: wobble speed in Hz (0.15-0.4 = classic cassette wow)
	chorusAmt = 0.3,      // KNOB: ensemble/chorus shimmer amount (0-1)
	saturation = 0.25,    // KNOB: warm tape-style drive/soft-clip (0-1)
	hissAmt = 0.015;      // KNOB: noise floor level (keep low, 0-0.03 range)

	var ratios, rootRatioChoices, keyTrig, keyRatio, rootDriftLfo, wowLfo, actualRoot;
	var voices, sig, sub, filtFreq, accent, core;
	var chorusSig, satSig, hiss;
	var verbBus, wet, shimmerSig;
	var numTaps, echoL, echoR, mixed;

	ratios = [1/1, 16/15, 9/8, 6/5, 5/4, 4/3, 45/32, 3/2, 8/5, 5/3, 9/5, 15/8, 2/1];

	rootRatioChoices = [1/1, 9/8, 6/5, 4/3, 3/2, 8/5];
	keyTrig = Dust.kr(keyChangeRate) + Impulse.kr(0);
	keyRatio = Demand.kr(keyTrig, 0, Drand(rootRatioChoices, inf));
	keyRatio = Lag3.kr(keyRatio, keyChangeGlide);

	rootDriftLfo = LFNoise2.kr(rootDriftRate).range(rootDriftAmt.neg, rootDriftAmt);

	// --- NEW: tape wobble — ONE shared LFO applied to the whole root,
	// unlike microDrift (which is independent per-voice/chorus-like).
	// This is what makes it feel like the whole thing is on old tape.
	wowLfo = LFNoise2.kr(wowRate).range(-1, 1) * (wowAmt / 12); // wowAmt in semitones -> octave fraction

	actualRoot = freq * keyRatio * (2 ** rootDriftLfo) * (2 ** wowLfo);

	voices = Array.fill(ratios.size, { |i|
		var ratio, oscFreq, env, driftLfo, tone, fadeSpeed;
		ratio = ratios[i];
		oscFreq = actualRoot * ratio;
		driftLfo = LFNoise2.kr(Rand(0.03, 0.09)).range(-1, 1) * microDrift;
		oscFreq = oscFreq * (2 ** (driftLfo / 12));
		fadeSpeed = fadeRate * Rand(0.4, 1.6);
		env = LFNoise1.kr(fadeSpeed).range(0, 1).max(0).pow(3);
		tone = SinOsc.ar(oscFreq) * env * (1 / (i + 1)).sqrt;
		tone = tone * (spread > (i / ratios.size));
		tone
	});
	sig = Mix(voices) * 0.45;

	sub = SinOsc.ar(actualRoot / 4) * LFNoise1.kr(0.05).range(0.5, 1).pow(2) * subAmt;
	sig = sig + sub;

	filtFreq = (brightness * 5000 + 300) * LFNoise2.kr(0.015).range(0.6, 1.05);
	sig = LPF.ar(sig, filtFreq.clip(80, 10000));

	accent = {
		var trig, accentFreq, accentEnv;
		trig = Dust.kr(accentDensity);
		accentFreq = actualRoot * (ratios ++ [5/2, 8/3, 3/1]).choose;
		accentEnv = EnvGen.kr(Env.perc(0.01, TRand.kr(2.0, 6.0, trig)), trig);
		SinOsc.ar(accentFreq * 2) * accentEnv * 0.15;
	}.value;

	core = sig + accent;

	// --- NEW: Chorus/ensemble — 3 short modulated delay copies mixed
	// with the dry signal. This is THE classic 80s pad "shimmer/width"
	// sound (Juno/D-50 chorus units), central to the vaporwave palette.
	chorusSig = Mix(Array.fill(3, { |i|
		var rate, depth, baseTime;
		rate = 0.1 + (i * 0.07);
		depth = 0.004;
		baseTime = 0.015 + (i * 0.008);
		DelayC.ar(core, 0.05, baseTime + (LFNoise2.kr(rate).range(0, depth)))
	})) / 3;
	core = (core * (1 - (chorusAmt * 0.5))) + (chorusSig * chorusAmt);

	// --- NEW: warm saturation — soft-clip drive for tape-style warmth ---
	satSig = (core * (1 + (saturation * 4))).tanh;
	core = (core * (1 - saturation)) + (satSig * saturation);

	numTaps = 3;
	echoL = Mix(Array.fill(numTaps, { |i|
		DelayC.ar(core, 40, echoTime * (i + 1)) * (echoFeedback ** (i + 1))
	})) * echoAmt;
	echoR = Mix(Array.fill(numTaps, { |i|
		DelayC.ar(core, 40, (echoTime * 1.37) * (i + 1)) * (echoFeedback ** (i + 1))
	})) * echoAmt;

	sig = [
		(core * 0.6) + echoL,
		(core * 0.6) + echoR,
	];

	sig = Balance2.ar(sig[0], sig[1], LFNoise2.kr(0.04).range(-0.2, 0.2));

	verbBus = Mix(sig) * 0.5;
	wet = GVerb.ar(
		verbBus,
		roomsize: roomSize.linlin(0, 1, 20, 300),
		revtime: roomSize.linlin(0, 1, 3, 18),
		damping: 0.4,
		drylevel: 0,
		earlyreflevel: 0.3,
		taillevel: 0.6,
	);

	shimmerSig = PitchShift.ar(wet, 0.2, 2.99, 0.01, 0.02) * shimmer;
	shimmerSig = FreeVerb.ar(shimmerSig, mix: 0.6, room: 0.9);

	mixed = sig + (wet * 0.6) + shimmerSig;

	// --- NEW: noise floor — subtle filtered hiss, like old tape/VHS ---
	hiss = HPF.ar(LPF.ar(PinkNoise.ar(1 ! 2), 6000), 500) * hissAmt;
	mixed = mixed + hiss;

	Out.ar(0, mixed * amp);
}).add;
)

(
~drone = Synth(\droneVapor, [
	\amp, 0.35,
	\freq, 55,
	\fadeRate, 0.25,
	\spread, 0.75,
	\brightness, 0.6,
	\microDrift, 0.02,
	\subAmt, 0.4,
	\roomSize, 0.7,
	\shimmer, 0.4,
	\accentDensity, 0.08,
	\keyChangeRate, 0.005,
	\keyChangeGlide, 20,
	\rootDriftAmt, 0.2,
	\rootDriftRate, 0.001,
	\echoTime, 8,
	\echoFeedback, 0.5,
	\echoAmt, 0.6,
	\wowAmt, 0.08,
	\wowRate, 0.25,
	\chorusAmt, 0.3,
	\saturation, 0.25,
	\hissAmt, 0.015,
]);
)

// --- LIVE CONTROL: vaporwave knobs -----------------------------------------

~drone.set(\chorusAmt, 0.6);   // strong 80s-pad shimmer/width
~drone.set(\chorusAmt, 0.1);   // subtle

~drone.set(\wowAmt, 0.2);      // more noticeable tape warble
~drone.set(\wowAmt, 0.02);     // barely-there wobble
~drone.set(\wowRate, 0.15);    // slower, more "old tape" lurch
~drone.set(\wowRate, 0.4);     // faster, more nervous wobble

~drone.set(\saturation, 0.5);  // heavier warm tape drive
~drone.set(\saturation, 0.0);  // clean, no drive

~drone.set(\hissAmt, 0.03);    // more present noise floor
~drone.set(\hissAmt, 0.0);     // silent/clean

~drone.free;

// =====================================================================
// DRONE SYNTH DEMO v9 — Speaker-safe version
// Fixes:
//  - Sub-bass was root/4 (~13.75 Hz at freq=55) — inaudible on most
//    speakers but still demands huge cone excursion = distortion/rattle.
//    Changed to root/2 (~27.5 Hz) which is still very deep/felt but
//    within range of most small-to-mid speakers.
//  - Added a hard safety Limiter on the final output — no matter what
//    knobs you turn or how things stack up, output can't clip/blow speakers.
//  - Added a gentle HPF safety net below subSafetyFreq to catch any
//    remaining inaudible sub-rumble from other layers (echo buildup etc).
// =====================================================================

s.boot;

(
SynthDef(\droneGiantSteps3, {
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
	keyChangeRate = 0.0,
	keyChangeGlide = 20,
	rootDriftAmt = 0.2,
	rootDriftRate = 0.001,
	echoTime = 8,
	echoFeedback = 0.5,
	echoAmt = 0.6,
	wowAmt = 0.08,
	wowRate = 0.25,
	chorusAmt = 0.3,
	saturation = 0.25,
	hissAmt = 0.015,
	chordStepTime = 60,
	chordGlideTime = 20,

	// --- NEW: speaker safety knobs ---
	subSafetyFreq = 45,    // KNOB: high-pass everything below this (Hz) — raise if speakers are small
	limiterCeiling = 0.85; // KNOB: hard ceiling, 0-1 — output physically cannot exceed this

	var ratios, rootRatioChoices, keyTrig, keyRatio;
	var chordSemitones, chordTrig, chordSemis, chordRatio, chordQualityIdx;
	var colorWeights, weightsSmoothed;
	var rootDriftLfo, wowLfo, actualRoot;
	var voices, sig, sub, filtFreq, accent, core;
	var chorusSig, satSig, hiss;
	var verbBus, wet, shimmerSig;
	var numTaps, echoL, echoR, mixed;

	ratios = [1/1, 16/15, 9/8, 6/5, 5/4, 4/3, 45/32, 3/2, 8/5, 5/3, 9/5, 15/8, 2/1];

	colorWeights = [
		[1.0, 1.0, 1.0], [0.1, 0.15, 0.2], [0.3, 0.4, 0.35], [0.2, 0.2, 0.9],
		[0.9, 0.8, 0.2], [0.4, 0.5, 0.45], [0.05, 0.5, 0.15], [0.9, 0.9, 0.85],
		[0.2, 0.25, 0.7], [0.5, 0.5, 0.3], [0.15, 0.8, 0.6], [0.7, 0.2, 0.2],
		[0.6, 0.5, 0.5],
	];

	chordSemitones = [0, -4, -8];
	chordTrig = Impulse.kr(chordStepTime.reciprocal) + Impulse.kr(0);
	chordSemis = Demand.kr(chordTrig, 0, Dseq(chordSemitones, inf));
	chordSemis = Lag3.kr(chordSemis, chordGlideTime);
	chordRatio = 2 ** (chordSemis / 12);

	chordQualityIdx = Demand.kr(chordTrig, 0, Dseq([0, 1, 2], inf));
	weightsSmoothed = colorWeights.collect({ |w|
		Lag3.kr(Select.kr(chordQualityIdx, w), chordGlideTime)
	});

	rootRatioChoices = [1/1, 9/8, 6/5, 4/3, 3/2, 8/5];
	keyTrig = Dust.kr(keyChangeRate) + Impulse.kr(0);
	keyRatio = Demand.kr(keyTrig, 0, Drand(rootRatioChoices, inf));
	keyRatio = Lag3.kr(keyRatio, keyChangeGlide);

	rootDriftLfo = LFNoise2.kr(rootDriftRate).range(rootDriftAmt.neg, rootDriftAmt);
	wowLfo = LFNoise2.kr(wowRate).range(-1, 1) * (wowAmt / 12);

	actualRoot = freq * chordRatio * keyRatio * (2 ** rootDriftLfo) * (2 ** wowLfo);

	voices = Array.fill(ratios.size, { |i|
		var ratio, oscFreq, env, driftLfo, tone, fadeSpeed;
		ratio = ratios[i];
		oscFreq = actualRoot * ratio;
		driftLfo = LFNoise2.kr(Rand(0.03, 0.09)).range(-1, 1) * microDrift;
		oscFreq = oscFreq * (2 ** (driftLfo / 12));
		fadeSpeed = fadeRate * Rand(0.4, 1.6);
		env = LFNoise1.kr(fadeSpeed).range(0, 1).max(0).pow(3);
		tone = SinOsc.ar(oscFreq) * env * (1 / (i + 1)).sqrt * weightsSmoothed[i];
		tone = tone * (spread > (i / ratios.size));
		tone
	});
	sig = Mix(voices) * 0.45;

	// FIXED: was actualRoot/4 (~13.75Hz, below what most speakers can
	// reproduce cleanly). Now actualRoot/2 (~27.5Hz) — still very deep
	// and felt, but reproducible on more speakers without straining.
	sub = SinOsc.ar(actualRoot / 2) * LFNoise1.kr(0.05).range(0.5, 1).pow(2) * subAmt;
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

	chorusSig = Mix(Array.fill(3, { |i|
		var rate, depth, baseTime;
		rate = 0.1 + (i * 0.07);
		depth = 0.004;
		baseTime = 0.015 + (i * 0.008);
		DelayC.ar(core, 0.05, baseTime + (LFNoise2.kr(rate).range(0, depth)))
	})) / 3;
	core = (core * (1 - (chorusAmt * 0.5))) + (chorusSig * chorusAmt);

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

	hiss = HPF.ar(LPF.ar(PinkNoise.ar(1 ! 2), 6000), 500) * hissAmt;
	mixed = mixed + hiss;

	// --- NEW: safety net, always on, not optional ---
	// 1) High-pass removes any inaudible sub-rumble that could still be
	//    hiding in there (from echo/reverb buildup etc.)
	// 2) Limiter makes it PHYSICALLY IMPOSSIBLE for output to exceed
	//    limiterCeiling, regardless of how loud things get internally.
	mixed = HPF.ar(mixed, subSafetyFreq);
	mixed = Limiter.ar(mixed * amp, limiterCeiling);

	Out.ar(0, mixed);
}).add;
)

(
~drone = Synth(\droneGiantSteps3, [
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
	\keyChangeRate, 0.0,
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
	\chordStepTime, 60,
	\chordGlideTime, 20,
	\subSafetyFreq, 45,
	\limiterCeiling, 0.85,
]);
)

// --- LIVE CONTROL: safety knobs ---------------------------------------

// If your speakers are small/cheap, raise this to protect them further:
~drone.set(\subSafetyFreq, 60);   // cuts more low end, safer for tiny speakers
~drone.set(\subSafetyFreq, 30);   // lets more sub through, for real subwoofers/monitors

~drone.free;

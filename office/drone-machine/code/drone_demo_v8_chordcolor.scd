// =====================================================================
// DRONE SYNTH DEMO v8 — Giant Steps + shifting chord color
// Adds: each of the 13 JI intervals has its own emphasis level per
// chord step (3 hand-tuned "color" sets), synced to the same trigger
// as the root progression and gliding at the same speed
// (chordGlideTime), so the harmonic color shifts along with the root.
// =====================================================================

s.boot;

(
SynthDef(\droneGiantSteps2, {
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
	chordGlideTime = 20;

	var ratios, rootRatioChoices, keyTrig, keyRatio;
	var chordSemitones, chordTrig, chordSemis, chordRatio, chordQualityIdx;
	var colorWeights, weightsSmoothed;
	var rootDriftLfo, wowLfo, actualRoot;
	var voices, sig, sub, filtFreq, accent, core;
	var chorusSig, satSig, hiss;
	var verbBus, wet, shimmerSig;
	var numTaps, echoL, echoR, mixed;

	ratios = [1/1, 16/15, 9/8, 6/5, 5/4, 4/3, 45/32, 3/2, 8/5, 5/3, 9/5, 15/8, 2/1];

	// --- Per-chord-step color weights, one row per interval, one
	// column per chord-quality (0 = "major7"-ish arrival color,
	// 1 = "dominant7"-ish tension color, 2 = "minor"-ish contrast color).
	// Hand-tuned to emphasize different intervals in each color.
	colorWeights = [
		[1.0, 1.0, 1.0],   // 1/1  (root always present)
		[0.1, 0.15, 0.2],  // 16/15 min2
		[0.3, 0.4, 0.35],  // 9/8  maj2
		[0.2, 0.2, 0.9],   // 6/5  min3   <- strong in "minor" color
		[0.9, 0.8, 0.2],   // 5/4  maj3   <- strong in "major7"/"dominant" colors
		[0.4, 0.5, 0.45],  // 4/3  P4
		[0.05, 0.5, 0.15], // 45/32 tritone <- strong in "dominant" color (tension)
		[0.9, 0.9, 0.85],  // 3/2  P5     (strong everywhere — stable anchor)
		[0.2, 0.25, 0.7],  // 8/5  min6   <- strong in "minor" color
		[0.5, 0.5, 0.3],   // 5/3  maj6
		[0.15, 0.8, 0.6],  // 9/5  min7   <- strong in "dominant"/"minor" colors
		[0.7, 0.2, 0.2],   // 15/8 maj7   <- strong in "major7" color only
		[0.6, 0.5, 0.5],   // 2/1  octave
	];

	// --- Giant Steps root cycle (major 3rds, from before) ---
	chordSemitones = [0, -4, -8];
	chordTrig = Impulse.kr(chordStepTime.reciprocal) + Impulse.kr(0);
	chordSemis = Demand.kr(chordTrig, 0, Dseq(chordSemitones, inf));
	chordSemis = Lag3.kr(chordSemis, chordGlideTime);
	chordRatio = 2 ** (chordSemis / 12);

	// Same trigger drives which "color" set is active, cycling 0,1,2 in lockstep.
	chordQualityIdx = Demand.kr(chordTrig, 0, Dseq([0, 1, 2], inf));

	// Smooth per-interval weight, glides at the same rate as the root itself.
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

	Out.ar(0, mixed * amp);
}).add;
)

(
~drone = Synth(\droneGiantSteps2, [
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
]);
)

~drone.free;

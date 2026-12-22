// =====================================================================
// DEEP NOTE JOURNEY — MAQAM edition
// Same swarm/distance/undertone engine as before, new chord book built
// on Middle Eastern maqam intervals — centrally the NEUTRAL 2nd and
// NEUTRAL 3rd (quarter-tones: pitches deliberately between Western
// minor and major). Rendered as 11-limit just-intonation ratios, a
// common bridge composers use between maqam and JI tuning:
//
//   12/11  = ~151 cents  neutral 2nd  (vs 12-TET min2=100 / maj2=200)
//   11/9   = ~347 cents  neutral 3rd  (vs 12-TET min3=300 / maj3=400)
//   11/8   = ~551 cents  "11th harmonic" 4th (no 12-TET equivalent —
//                         used for Saba's characteristic diminished 4th)
//   11/6   = ~1049 cents neutral 7th  (vs 12-TET maj7=1100)
//
// Chord book moves through several maqamat (plural of maqam), fragile
// to massive, each with a distinct character:
//   Rast      - spacious, neutral 3rd, the "home" maqam feel
//   Bayati    - neutral 2nd is the signature color
//   Hijaz     - exotic augmented 2nd (b2 + natural 3) — the classic
//               "snake charmer" sound, but NOT microtonal itself
//   Saba      - melancholic, uses the 11/8 diminished 4th — very
//               distinctly non-Western, no clean tempered equivalent
//   Kurd      - dark, phrygian-like full semitone b2
//   Nahawand  - fuller/resolved, harmonic-minor-like
//   Vast      - big finale stacking neutral 3rd + neutral 7th widely
// =====================================================================

s.boot;

// --- SynthDef: identical engine to the previous version ---------------
(
SynthDef(\deepNoteJourney, {
	arg
	freqArray = #[55, 82.5, 110, 137.5, 165, 192.5, 220, 247.5,
		275, 302.5, 330, 357.5, 385, 412.5, 440, 467.5,
		495, 522.5, 550, 577.5, 605, 632.5, 660, 687.5],
	ampArray = #[1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1],
	glideTimes = #[20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20],
	masterAmp = 0.3,
	brightness = 0.35,
	roomSize = 0.85,
	preDelay = 0.4,
	echoTime = 2.5,
	echoDecay = 0.55,
	echoAmt = 0.4,
	underAmt = 0.3,
	underLagTime = 140,
	limiterCeiling = 0.85,
	subSafetyFreq = 40;

	var voices, core, filtFreq;
	var underRoot, under;
	var echoL, echoR, sig, wet, mixed;
	var numTaps;

	voices = Array.fill(24, { |i|
		var f, a, o1, o2, tri, tone, panPos;
		f = Lag3.kr(freqArray[i], glideTimes[i]);
		a = Lag3.kr(ampArray[i], glideTimes[i] * 0.6);

		o1 = SinOsc.ar(f * (2 ** (3 / 1200)));
		o2 = SinOsc.ar(f * (2 ** (-3 / 1200)));
		tri = LFTri.ar(f) * 0.15;

		tone = (((o1 + o2) * 0.5) * 0.85) + tri;
		panPos = Rand(-0.7, 0.7);
		Pan2.ar(tone * a, panPos)
	});

	core = Mix(voices) * 0.09;

	filtFreq = (brightness * 4500 + 500) * LFNoise2.kr(0.015).range(0.85, 1.0);
	core = LPF.ar(core, filtFreq.clip(300, 8000));

	underRoot = Lag3.kr(freqArray[0] * 0.5, underLagTime);
	under = (SinOsc.ar(underRoot) * 0.7) + (SinOsc.ar(underRoot * 1.5) * 0.3);
	under = LPF.ar(under, 350) * underAmt;
	core = core + under;

	core = DelayN.ar(core, 1.0, preDelay);

	numTaps = 4;
	echoL = Mix(Array.fill(numTaps, { |i|
		var tap = DelayC.ar(core, 25, echoTime * (i + 1));
		tap = LPF.ar(tap, 4500 - (i * 900));
		tap * (echoDecay ** (i + 1))
	})) * echoAmt;
	echoR = Mix(Array.fill(numTaps, { |i|
		var tap = DelayC.ar(core, 25, (echoTime * 1.3) * (i + 1));
		tap = LPF.ar(tap, 4500 - (i * 900));
		tap * (echoDecay ** (i + 1))
	})) * echoAmt;

	sig = [(core * 0.7) + echoL, (core * 0.7) + echoR];

	wet = GVerb.ar(
		Mix(sig) * 0.5,
		roomsize: roomSize.linlin(0, 1, 40, 300),
		revtime: roomSize.linlin(0, 1, 5, 20),
		damping: 0.5,
		drylevel: 0,
		earlyreflevel: 0.25,
		taillevel: 0.65,
	);

	mixed = sig + (wet * 0.7);

	mixed = HPF.ar(mixed, subSafetyFreq);
	mixed = Limiter.ar(mixed * masterAmp, limiterCeiling);

	Out.ar(0, mixed);
}).add;
)

// --- Start synth ---------------------------------------------------------
(
~voice = Synth(\deepNoteJourney, [
	\masterAmp, 0.3,
	\brightness, 0.3,
	\roomSize, 0.85,
	\preDelay, 0.4,
	\echoTime, 2.5,
	\echoDecay, 0.55,
	\echoAmt, 0.4,
	\underAmt, 0.3,
	\underLagTime, 140,
]);
)

// --- Chord book: maqam-flavored, quarter-tone intervals included ----------
(
~chordBook = [
	// Rast: spacious, neutral 3rd is the signature color
	[[1, 11/9, 3/2],                          0.3, 2, "Rast (neutral 3rd, open)"],

	// Bayati: neutral 2nd emerges above the open 5th
	[[1, 12/11, 4/3, 3/2],                    0.5, 3, "Bayati (neutral 2nd)"],

	// Hijaz: exotic augmented 2nd between b2 and natural 3
	[[1, 16/15, 5/4, 3/2, 8/5],               0.7, 3, "Hijaz (augmented 2nd)"],

	// Saba: melancholic, features the 11/8 "diminished 4th" — the
	// most distinctly non-Western interval in this whole progression
	[[1, 12/11, 6/5, 11/8, 3/2],              0.35, 4, "Saba (11/8, no Western equivalent)"],

	// Kurd: dark, phrygian-like, full semitone above root
	[[1, 16/15, 6/5, 4/3, 3/2, 8/5, 9/5],     0.65, 3, "Kurd (phrygian-like)"],

	// Fragile interlude before the big arrivals
	[[1, 11/9, 3/2],                          0.2, 4, "Rast Echo (fragile)"],

	// Nahawand: fuller, harmonic-minor-like resolution
	[[1, 9/8, 6/5, 4/3, 3/2, 8/5, 15/8],      0.85, 4, "Nahawand (resolved)"],

	// Vast: big finale — neutral 3rd AND neutral 7th stacked wide
	[[1, 11/9, 3/2, 11/6, 2, 22/9, 3],        1.0, 5, "Vast (neutral 3rd + neutral 7th, massive)"],
];
)

// --- Journey knobs (live-tweakable) ---------------------------------------
(
~baseRootFreq = 65;
~megaRootDriftAmt = 0.08;
~megaRootStep = 0.01;

~sweepTimeBase = 30;
~sweepVariance = 0.4;
~holdTime = 25;
)

// --- Start journey ---------------------------------------------------------
(
~chapterIndex = 0;
~baseRootLog = ~baseRootFreq.log2;

~journey = Routine({
	loop {
		var chord, ratios, density, spreadOctaves, label;
		var numVoices, m, targetFreqs, targetAmps, glides, activeFlags, sortedIdx;
		var root, maxGlide, gaussSmall;

		chord = ~chordBook[~chapterIndex % ~chordBook.size];
		ratios = chord[0]; density = chord[1]; spreadOctaves = chord[2]; label = chord[3];

		gaussSmall = ((1.0.rand2) * ~megaRootStep);
		~baseRootLog = (~baseRootLog + gaussSmall).clip(
			~baseRootFreq.log2 - ~megaRootDriftAmt,
			~baseRootFreq.log2 + ~megaRootDriftAmt
		);
		root = 2.pow(~baseRootLog);

		numVoices = 24;
		m = ratios.size;

		targetFreqs = Array.fill(numVoices, { |i|
			var group, copy, totalCopies, offset;
			group = i % m;
			copy = i div: m;
			totalCopies = (numVoices / m).ceil;
			offset = if(totalCopies > 1) {
				(copy - ((totalCopies - 1) / 2)) * (spreadOctaves / (totalCopies - 1))
			} { 0 };
			root * ratios[group] * (2 ** offset)
		});

		sortedIdx = (0..numVoices - 1).sort({ |a, b|
			(targetFreqs[a] / root).log2.abs < (targetFreqs[b] / root).log2.abs
		});
		activeFlags = Array.fill(numVoices, { 0 });
		sortedIdx.keep((numVoices * density).round.asInteger.max(1)).do({ |idx| activeFlags[idx] = 1 });

		targetAmps = Array.fill(numVoices, { |i| activeFlags[i] * rrand(0.8, 1.0) });

		glides = Array.fill(numVoices, { ~sweepTimeBase * (1 + (1.0.rand2 * ~sweepVariance)) });
		maxGlide = glides.maxItem;

		("Chapter " ++ ~chapterIndex ++ ": " ++ label).postln;

		~voice.set(\freqArray, targetFreqs, \ampArray, targetAmps, \glideTimes, glides);

		(maxGlide + ~holdTime).wait;

		~chapterIndex = ~chapterIndex + 1;
	}
}).play(AppClock);
)

// --- LIVE CONTROL ----------------------------------------------------------

~sweepTimeBase = 45;
~holdTime = 40;

~voice.set(\roomSize, 0.95);
~voice.set(\preDelay, 0.7);
~voice.set(\echoAmt, 0.55);
~voice.set(\underAmt, 0.5);
~voice.set(\underLagTime, 240);
~voice.set(\brightness, 0.25);

// --- Stop --------------------------------------------------------------
~journey.stop;
~voice.free;

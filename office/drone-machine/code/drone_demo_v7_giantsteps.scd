// =====================================================================
// drone_demo_v7_giantsteps.scd — ORIGINAL EXCERPT (not complete)
// Copied verbatim from the drone-machine handoff, section 3.7,
// where it was marked "ORIGINAL, excerpt" — copied from the build chats.
// This is a fragment of the original file, not the whole patch;
// it will not run on its own.
// Nothing below this header has been edited.
// =====================================================================

	// --- Giant Steps root cycle: 0, -4, -8 semitones (major 3rds down),
	// then wraps back to 0 — the exact "Coltrane changes" root motion,
	// just stretched to minutes instead of beats.
	chordSemitones = [0, -4, -8];
	chordTrig = Impulse.kr(chordStepTime.reciprocal) + Impulse.kr(0);
	chordSemis = Demand.kr(chordTrig, 0, Dseq(chordSemitones, inf));

// =====================================================================
// vowel_sample.scd — ORIGINAL EXCERPT (not complete)
// Copied verbatim from the drone-machine handoff, section 3.16,
// where it was marked "ORIGINAL, excerpt" — copied from the build chats.
// This is a fragment of the original file, not the whole patch;
// it will not run on its own.
// Nothing below this header has been edited.
// =====================================================================

    gA = TGrains.ar(2, trig, bufA, rateA, posA, grainDur, 0, amp, 4);
    gB = TGrains.ar(2, trig, bufB, rateB, posB, grainDur, 0, amp, 4);

    sig = (gA * (1 - morph)) + (gB * morph);

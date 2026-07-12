import Toybox.Attention;
import Toybox.Lang;

// Sounds and haptics. Every call is guarded so devices without a
// beeper (or with system sounds off) degrade silently. Tones fire on
// game events only — never per-frame.
module Sfx {

    function tone(t as Attention.Tone) as Void {
        if (Attention has :playTone) {
            Attention.playTone(t);
        }
    }

    // count = number of short pulses
    function vibrate(count as Number) as Void {
        if (Attention has :vibrate) {
            var vibeData = new Array<Attention.VibeProfile>[count];
            for (var i = 0; i < count; i++) {
                vibeData[i] = new Attention.VibeProfile(50, 100);
            }
            Attention.vibrate(vibeData);
        }
    }

    function hit() as Void { tone(Attention.TONE_KEY); }
    function miss() as Void { tone(Attention.TONE_ALERT_LO); }
    function levelUp() as Void { tone(Attention.TONE_ALERT_HI); }
    function gameOver() as Void { tone(Attention.TONE_FAILURE); }
    function newBest() as Void { tone(Attention.TONE_SUCCESS); }
    function countTick() as Void { tone(Attention.TONE_KEY); }
    function go() as Void { tone(Attention.TONE_START); }
}

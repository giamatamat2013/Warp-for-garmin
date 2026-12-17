import Toybox.Lang;
import Toybox.Test;

// Compiled only with monkeyc -t.
(:test :mediumGames)
function fishingCombo(logger as Test.Logger) as Boolean {
    var view = new FishingView();
    view.award(3);  // combo 1
    view.award(5);  // combo 2
    Test.assertEqual(view.score(), 13);
    view.award(0);  // an empty cast ends the combo
    view.award(1);
    Test.assertEqual(view.score(), 14);
    return true;
}

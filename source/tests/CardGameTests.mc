import Toybox.Lang;
import Toybox.Test;

// Compiled only with monkeyc -t.
(:test :bigGames)
function blackjackHandValue(logger as Test.Logger) as Boolean {
    var view = new BlackjackView();
    Test.assertEqual(view.handValue([0, 12] as Array<Number>), 21);     // ace + king
    Test.assertEqual(view.handValue([0, 13] as Array<Number>), 12);     // two aces
    Test.assertEqual(view.handValue([0, 9, 8] as Array<Number>), 20);   // ace counts 1 after a 10 + 9
    Test.assertEqual(view.handValue([12, 25, 1] as Array<Number>), 22); // bust
    return true;
}

(:test :bigGames)
function shuffleKeepsEveryCard(logger as Test.Logger) as Boolean {
    var deck = Cards.shuffled();
    Test.assertEqual(deck.size(), 52);
    for (var i = 0; i < 52; i++) {
        Test.assert(deck.indexOf(i) >= 0);
    }
    return true;
}

(:test :bigGames)
function tennisScoring(logger as Test.Logger) as Boolean {
    var view = new TennisView();
    for (var i = 0; i < 3; i++) {
        view.point(0);
        view.point(1);
    }
    Test.assertEqual(view.scoreText(), "Deuce");
    view.point(1);
    Test.assertEqual(view.scoreText(), "Advantage CPU");
    view.point(0);
    view.point(1);
    view.point(1);
    Test.assertEqual(view.scoreText(), "0 - 0"); // game to the watch
    for (var i = 0; i < 8; i++) {
        view.point(1);
    }
    Test.assert(view.isGameOver()); // three games win the match
    return true;
}

# splitting artist credits, the part of the project most likely to go wrong without anyone noticing

from artists import clean, find_acts, split_credit


def test_clean_drops_discogs_markers():
    assert clean("Josh Butler (3)") == "Josh Butler"
    assert clean("The Shapeshifters*") == "The Shapeshifters"
    assert clean("   ") is None


def test_collaborations_split_on_the_usual_joins():
    assert split_credit("Moby X Anfisa Letyago", set()) == ["Moby", "Anfisa Letyago"]
    assert split_credit("Spoon*, Harris* & Obernik*", set()) == ["Spoon", "Harris", "Obernik"]
    assert split_credit("Kerri Chandler Pres. Kaoz 6:23", set()) == ["Kerri Chandler", "Kaoz 6:23"]


def test_various_and_unknown_are_not_artists():
    assert split_credit("Various", set()) == []
    assert split_credit("Unknown Artist", set()) == []


def test_a_repeated_duo_is_one_act():
    credits = ["Walker & Royce", "Walker & Royce", "Rybo"]
    assert find_acts(credits) == {"Walker & Royce"}


def test_a_repeated_collaboration_is_not_an_act_when_one_side_releases_solo():
    credits = ["Audiojack & Kevin Knapp", "Audiojack & Kevin Knapp", "Audiojack"]
    assert find_acts(credits) == set()


def test_known_acts_survive_inside_longer_credits():
    acts = {"Walker & Royce"}
    assert split_credit("Walker & Royce, Rybo", acts) == ["Walker & Royce", "Rybo"]
    assert split_credit("Walker & Royce Feat. Sam Gray", acts) == ["Walker & Royce", "Sam Gray"]

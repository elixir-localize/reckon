defmodule Reckon.Tokenizer.SaidWithTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "so many of a measure is all of it" do
    assert_answers([
      {:en, "6 bottles of 750 ml", "4,500 milliliters"},
      {:en, "5 weeks of 38 hours", "190 hours"},
      {:en, "2 slices of 30 g + 10 g", "70 grams"},
      {:de, "4 Kisten zu 5 kg", "20 Kilogramm"},
      {:fr, "6 bouteilles de 750 ml", "4 500 millilitres"},
      {:es, "5 semanas de 38 horas", "190 horas"}
    ])
  end

  test "a measure of a smaller one, or with no thing to count, is not" do
    assert_answers([
      {:en, "2 minutes of 3 hours", "1.111111%"},
      {:en, "page 3 of 5 kg", :refused},
      {:de, "10 km zu Meilen", "6,213712 Meilen"}
    ])
  end

  test "a price is a head" do
    assert_answers([
      {:en, "12 people at €35 a head", "€420.00"},
      {:en, "€35 a head for 12 people", "€420.00"},
      {:de, "12 Personen zu 35 € pro Kopf", "420,00 €"}
    ])
  end

  test "a comma before a discount is no part of it" do
    assert_answers([
      {:en, "€120, 25% off", "€90.00"},
      {:de, "120 €, 25 % Rabatt", "90,00 €"},
      {:en, "€120, 25%", :refused},
      {:en, "€20, 10% tip", "€22.00"}
    ])
  end

  test "a break is taken from the day" do
    assert_answers([
      {:en, "9am to 5pm with a 30 min break", "7 hours, 30 minutes"},
      {:fr, "de 9h à 17h avec 1 heure de pause", "7 heures"},
      {:ja, "9時から17時、休憩30分", "7 時間 30 分"}
    ])
  end

  test "a length beside both its ends is said twice" do
    assert_answers([
      {:en, "2 weeks from June 1 to June 15", :refused},
      {:en, "2 weeks from June 1, 2027", "June 15, 2027"},
      {:en, "June 1, 2027 to June 15, 2027 + 2 weeks", "28 days"}
    ])
  end
end

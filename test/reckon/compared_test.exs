defmodule Reckon.ComparedTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "which part one number is of another" do
    assert_answers([
      {:en, "what percent is 50 of 200", "25%"},
      {:en, "20 is what % of 200", "10%"},
      {:de, "wie viel Prozent sind 50 von 200", "25 %"},
      {:fr, "quel pourcentage représente 50 sur 200", "25 %"},
      {:es, "qué porcentaje es 50 de 200", "25 %"},
      {:ja, "200のうち50は何パーセント", "25%"}
    ])
  end

  test "a change in percent is worked out from the measures and not their numbers" do
    assert_answers([
      {:en, "percent change from 50 km to 60 km", "20%"},
      {:ja, "50 kmから60 mへの変化率", "-99.88%"}
    ])
  end
end

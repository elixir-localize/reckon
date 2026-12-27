defmodule Reckon.Sky.UnreadTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "what an answer would leave out refuses the line" do
    assert_answers([
      {:en, "sunset in Berlin and Paris", :refused},
      {:en, "sunrise and sunset in Berlin", :refused},
      {:en, "1 hour before sunset in Berlin", :refused},
      {:en, "an hour before sunset in Berlin", :refused},
      {:en, "sunset in Berlin + 1 hour", :refused},
      {:en, "sunset in Berlin in 2027", :refused},
      {:en, "sunset in Berlin on June 1 and June 2", :refused},
      {:en, "moon phase in 2027", :refused}
    ])
  end

  test "a remark and the country of a city do not" do
    for line <- ["sunset in Berlin for 5 people", "sunset in Vancouver, Canada"] do
      assert {:ok, _sunset} = Reckon.calculate(line, locale: :en)
    end
  end

  test "a line with a price is what was paid" do
    assert_answers([{:en, "sunset dinner in Paris €50", "€50.00"}])
  end

  test "a place that is only words is named whole where it is refused" do
    for {line, name} <- [{"sunset in MAD", "MAD"}, {"sunset in St Albans", "St Albans"}] do
      assert {:error, {:unknown_place, ^name}} = Reckon.calculate(line, locale: :en)
    end
  end
end

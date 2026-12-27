defmodule Reckon.Tokenizer.SpokenSumsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a sum in words" do
    assert_answers([
      {:en, "double 40", "80"},
      {:en, "half of 50", "25"},
      {:en, "square root of 16", "4"},
      {:de, "Quadratwurzel aus 16", "4"},
      {:fr, "racine carrée de 16", "4"},
      {:es, "raíz cuadrada de 16", "4"},
      {:ja, "16の平方根", "4"}
    ])
  end

  test "a function that is not worked out" do
    assert_answers([
      {:en, "sin(30)", :refused},
      {:en, "5 factorial", :refused},
      {:en, "10 choose 2", :refused},
      {:en, "17 modulo 5", :refused}
    ])
  end

  test "a number that is of something else" do
    assert_answers([
      {:en, "0xff", :refused},
      {:en, "0x10", :refused},
      {:en, "1..5", :refused},
      {:en, "555-123-4567", :refused},
      {:en, "555-1234", :refused},
      {:en, "555 - 1234", "-679"},
      {:en, "8 plus minus 5", "3"},
      {:en, "plus minus 5", :refused}
    ])
  end

  test "what is asked of a year or a day and not worked out" do
    assert_answers([
      {:en, "is 2028 a leap year", :refused},
      {:de, "ist 2028 ein Schaltjahr", :refused},
      {:en, "Easter 2027", :refused},
      {:ja, "週に2回", :refused}
    ])
  end

  test "a power or a root that may be of the number alone is refused" do
    assert_answers([
      {:en, "3 m squared", :refused},
      {:en, "√16 m²", :refused},
      {:en, "square root of 16 km", :refused},
      {:ja, "16ユーロの平方根", :refused},
      {:en, "√16", "4"}
    ])
  end

  test "a power said before its number" do
    assert_answers([
      {:en, "the square of 5", "25"},
      {:de, "Quadrat von 5", "25"},
      {:fr, "le cube de 3", "27"},
      {:es, "el cuadrado de 5", "25"}
    ])
  end
end

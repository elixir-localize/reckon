defmodule Reckon.Tokenizer.WrittenYearsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a year apart from its date" do
    assert_answers([
      {:es, "5 de junio del 2027", "5 de junio de 2027"},
      {:es, "sábado, 5 de junio de 2027", "5 de junio de 2027"}
    ])
  end
end

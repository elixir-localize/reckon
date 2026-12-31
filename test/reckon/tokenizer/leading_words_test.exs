defmodule Reckon.Tokenizer.LeadingWordsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "what a line is about is left before what it says" do
    assert_answers([
      {:en, "dentist June 5 at 2:30pm", "Jun 5, 2027, 2:30 PM"},
      {:en, "weekly meeting on Monday in June",
       "5 dates · Jun 7, 2027, Jun 14, 2027, Jun 21, 2027, Jun 28, 2027 …"},
      {:en, "$50 Mother's Day flowers", "$50.00"},
      {:fr, "18h réunion", "18:00"},
      {:en, "pay 30% of 200", "60"}
    ])
  end
end

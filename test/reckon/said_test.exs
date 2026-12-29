defmodule Reckon.SaidTest do
  use ExUnit.Case, async: true

  alias Reckon.{Said, Tags, Tokenizer}

  test "a token has what its word does in its sentence" do
    tokens = tokens("9時から17時まで", "ja")

    assert Enum.map(tokens, & &1.said) |> Enum.reject(&is_nil/1) |> Enum.take(1) == [:from]
  end

  test "a language whose words say it by their place has none" do
    tokens = tokens("from 9am until 5pm", "en")

    assert Enum.all?(tokens, &is_nil(&1.said))
  end

  test "a role is of the line's own language" do
    word = Said.word(:from, :ja)

    assert Said.role(word, :ja) == :from
    assert is_nil(Said.role(word, :en))
    assert is_nil(Said.role("no such word", :ja))
  end

  test "a token made for a role has its word" do
    token = Said.token(:from, :ja)

    assert {token.kind, token.said} == {:word, :from}
    assert token.source == Said.word(:from, :ja)
  end

  defp tokens(text, language) do
    {:ok, tokens} = Tokenizer.tokenize(text, locale: Tags.tag(language))

    tokens
  end
end

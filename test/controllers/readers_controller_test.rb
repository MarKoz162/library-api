require "test_helper"

class ReadersControllerTest < ActionDispatch::IntegrationTest
  test "GET /readers lists readers sorted by name" do
    create_reader(name: "Zoe")
    create_reader(name: "Ann")

    get readers_path, as: :json

    assert_response :ok
    assert_equal %w[Ann Zoe], json.map { it["name"] }
  end

  test "GET /readers/:id shows a reader" do
    reader = create_reader

    get reader_path(reader), as: :json

    assert_response :ok
    assert_equal reader.card_number, json["card_number"]
    assert_equal reader.email, json["email"]
  end

  test "GET /readers/:id returns 404 for an unknown reader" do
    get reader_path(id: 0), as: :json

    assert_response :not_found
    assert_equal [ "Reader not found" ], json["errors"]
  end

  test "POST /readers creates a reader" do
    assert_difference -> { Reader.count }, 1 do
      post readers_path, params: { card_number: "000777", name: "Ann", email: "Ann@Example.com" }, as: :json
    end

    assert_response :created
    assert_equal "000777", json["card_number"]
    assert_equal "ann@example.com", json["email"]
  end

  test "POST /readers rejects a duplicate email" do
    create_reader(email: "ann@example.com")

    post readers_path, params: { card_number: "000777", name: "Ann", email: "ann@example.com" }, as: :json

    assert_response :unprocessable_entity
    assert_equal [ "Email has already been taken" ], json["errors"]
  end

  private

  def json
    response.parsed_body
  end
end

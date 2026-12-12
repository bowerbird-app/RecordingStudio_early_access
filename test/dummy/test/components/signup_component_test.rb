# frozen_string_literal: true

require "test_helper"

class SignupComponentTest < ViewComponent::TestCase
  test "renders default and custom copy" do
    render_inline RecordingStudioEarlyAccess::Signup::Component.new

    assert_includes rendered_content, "Get early access"
    assert_includes rendered_content, "Be among the first to get access when we launch."
    assert_includes rendered_content, "type=\"submit\""
    assert_includes rendered_content, 'placeholder="Email address"'
    assert_includes rendered_content, 'aria-label="Email address"'
    assert_includes rendered_content, "flex flex-col gap-3 sm:flex-row sm:items-start"
    assert_includes rendered_content, "min-w-0 w-full sm:flex-1"
    assert_includes rendered_content, "w-full sm:w-auto shrink-0"
    assert_pill_email_and_button
    assert_includes rendered_content, "fp-card"
    assert_includes rendered_content, "fp-heading"
    assert_match(/name="card"[^>]*value="true"/, rendered_content)
    refute_includes rendered_content, "<label"

    render_inline RecordingStudioEarlyAccess::Signup::Component.new(
      heading: "Join the list",
      description: nil,
      button_text: "Join",
      success_message: "You are on the list."
    )

    assert_includes rendered_content, "Join the list"
    refute_includes rendered_content, "Be among the first to get access when we launch."
    assert_includes rendered_content, "Join"
  end

  test "renders the success message from a registration result" do
    result = RecordingStudioEarlyAccess::Registration::Result.new(status: :created, registration: nil, error: nil)
    presented = RecordingStudioEarlyAccess::Signup::Component.presented(
      "success_message" => "You're on the list."
    )

    render_inline RecordingStudioEarlyAccess::Signup::Component.new(**presented, result: result)

    assert_includes rendered_content, "You&#39;re on the list."
    refute_includes rendered_content, "when early access becomes available"
    refute_includes rendered_content, "&amp;#39;"
    refute_includes rendered_content, "<form"
  end

  test "host copy stays plain text when it contains an apostrophe or a tag" do
    presented = RecordingStudioEarlyAccess::Signup::Component.presented(
      "heading" => "You're <b>in</b>",
      "description" => "",
      "button_text" => "Go",
      "success_message" => "We'll write"
    )

    render_inline RecordingStudioEarlyAccess::Signup::Component.new(**presented)

    assert_includes rendered_content, "You&#39;re in"
    refute_includes rendered_content, "<b>"
    refute_includes rendered_content, "&amp;#39;"
  end

  test "a blank heading and no card leave the field and button" do
    render_inline RecordingStudioEarlyAccess::Signup::Component.new(
      heading: nil,
      description: nil,
      card: false
    )

    assert_includes rendered_content, 'placeholder="Email address"'
    assert_includes rendered_content, "type=\"submit\""
    assert_pill_email_and_button
    assert_match(/name="heading"[^>]*value=""/, rendered_content)
    assert_match(/name="card"[^>]*value="false"/, rendered_content)
    refute_includes rendered_content, "fp-heading"
    refute_includes rendered_content, "fp-card"
    refute_includes rendered_content, "Be among the first to get access when we launch."

    presented = RecordingStudioEarlyAccess::Signup::Component.presented(
      "heading" => "",
      "description" => "",
      "card" => "false"
    )

    assert_nil presented[:heading]
    assert_nil presented[:description]
    assert_equal false, presented[:card]

    omitted = RecordingStudioEarlyAccess::Signup::Component.presented({})

    assert_equal "Get early access", omitted[:heading]
    assert_equal true, omitted[:card]
    assert_equal false, RecordingStudioEarlyAccess::Signup::Component.presented("card" => false)[:card]
  end

  test "renders nothing when collection is disabled" do
    RecordingStudioEarlyAccess.configuration.enabled = false

    render_inline RecordingStudioEarlyAccess::Signup::Component.new

    assert_equal "", rendered_content.to_s.strip
  ensure
    RecordingStudioEarlyAccess.configuration.enabled = true
  end

  private

  def assert_pill_email_and_button
    html = Nokogiri::HTML.fragment(rendered_content)
    email = html.at_css('input[name="email"]')
    button = html.at_css('button[type="submit"]')

    assert email, "expected an email field"
    assert button, "expected a submit button"
    assert_includes email["class"].to_s, "rounded-[var(--form-control-round-radius)]"
    assert_includes button["class"].to_s, "rounded-[var(--button-round-border-radius)]"
  end
end

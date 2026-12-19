# frozen_string_literal: true

require 'bundler/setup'
require 'invent'
require 'minitest/autorun'
require 'fileutils'

STDOUT.sync = true
STDERR.sync = true

module Minitest::Assertions
  def assert_in_range exp_range, act
    msg = message(msg) { "Expected #{mu_pp(act)} to be in range #{mu_pp(exp_range)}" }
    assert exp_range.include?(act), msg
  end

  def assert_response exp_body, exp_content_type, req
    status = req.response_status
    msg = message(msg) { "Expected HTTP status 200 OK, but instead got #{status}" }
    assert_equal 200, status, msg

    actual = req.adapter.body
    assert_equal exp_body.gsub("\n", ''), actual&.gsub("\n", '')

    return unless exp_content_type

    if Symbol === exp_content_type
      exp_content_type = Syntropy::MimeTypes[exp_content_type]
    end
    actual = req.response_content_type

    assert_equal exp_content_type, actual
  end
end

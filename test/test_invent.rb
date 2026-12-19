# frozen_string_literal: true

require_relative 'helper'

class InventTest < Minitest::Test
  FIXTURES_ROOT = File.expand_path(File.join(__dir__, 'fixtures'))

  def test_get_sections
    path = File.join(FIXTURES_ROOT, 'non-existent.rb')
    assert_raises(Errno::ENOENT) { Invent::Document.get_sections(path) }

    path = File.join(FIXTURES_ROOT, 'basic.rb')
    sections = Invent::Document.get_sections(path)

    assert_kind_of Array, sections
    assert_equal 4, sections.size

    assert_kind_of Invent::MarkdownSection, sections[0]
    assert_kind_of Invent::CodeSection,     sections[1]
    assert_kind_of Invent::MarkdownSection, sections[2]
    assert_kind_of Invent::CodeSection,     sections[3]

    assert_equal '## Foobar', sections[0].markdown
    assert_equal '1 + 1',     sections[1].source_code
    assert_equal 'ABC',       sections[2].markdown
    assert_equal '2 + 2',     sections[3].source_code
  end

  def test_make_renderer
    path = File.join(FIXTURES_ROOT, 'basic.rb')
    sections = Invent::Document.get_sections(path)

    lambda = Invent::Render.make_renderer(sections, root: FIXTURES_ROOT)
  end

  def test_eval_section
    path = File.join(FIXTURES_ROOT, 'basic.rb')
    sections = Invent::Document.get_sections(path)

    b = Object.new.instance_eval { binding }
    
    v = Invent::Evaluate.eval_section(sections[1], b)
    assert_equal 2, v
    
    v = Invent::Evaluate.eval_section(sections[3], b)
    assert_equal 4, v
  end

  def test_eval_section_lvars
    path = File.join(FIXTURES_ROOT, 'lvars.rb')
    sections = Invent::Document.get_sections(path)
    assert_equal 2, sections.size

    b = Object.new.instance_eval { binding }
    
    v = Invent::Evaluate.eval_section(sections[0], b)
    assert_equal 1, v
    
    v = Invent::Evaluate.eval_section(sections[1], b)
    assert_equal 3, v
  end    
end

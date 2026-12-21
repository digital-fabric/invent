require_relative './lib/invent/version'

Gem::Specification.new do |s|
  s.name        = 'invent'
  s.summary     = 'Live programming for Ruby'
  s.version       = Invent::VERSION
  s.licenses      = ['MIT']
  s.author        = 'Sharon Rosner'
  s.email         = 'sharon@noteflakes.com'
  s.files         = `git ls-files`.split

  s.homepage      = 'https://github.com/digital-fabric/invent'
  s.metadata      = {
    'homepage_uri' => 'https://github.com/digital-fabric/invent',
    'documentation_uri' => 'https://www.rubydoc.info/gems/invent',
    'changelog_uri' => 'https://github.com/digital-fabric/invent/blob/main/CHANGELOG.md'
  }
  s.rdoc_options  = ['--title', 'Invent', '--main', 'README.md']
  s.extra_rdoc_files = ['README.md']
  s.require_paths = ['lib']
  s.required_ruby_version = '>= 4.0'
  s.executables = ['invent']

  s.add_dependency 'syntropy',  '~>0.56.0'
  s.add_dependency 'steadfast',  '~>0.11.0'
  s.add_dependency 'syntax_tree'

  s.add_development_dependency 'rake'
  s.add_development_dependency 'minitest'
end

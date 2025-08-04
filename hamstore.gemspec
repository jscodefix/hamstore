require 'rake'

spec = Gem::Specification.new do |s|
  s.name          = 'hamstore'
  s.executables  << 'hamstore.rb'
  s.license       = 'MIT'
  s.version       = '0.2.0'
  s.author        = ['Jeff Sheffel', 'Expert Services']
  s.email         = 'jscodefix@sheffel.org'
  s.homepage      = 'http://www.sheffel.org'
  s.summary       = 'A simple yet convenient data store for pipeline instance metadata.'
  s.description   = "Hamstore is an easy, lightweight way to store data about your pipeline instances. As you go through your pipeline, you're going to produce a lot of information that's relevant to your pipeline instance, and having to store that in a text file or pass parameters between jobs can get very unwieldy very quickly. Hamstore utilizes two AWS services (Dyanmo DB and Key Management Service) to provide an easy way to securely store the data your pipeline needs, without the bother of having to set it up yourself."
  s.files         = ['lib/hamstore.rb']
  s.require_paths << 'lib'
  s.require_paths << 'bin'
  s.required_ruby_version = '>= 3.0'
  s.add_runtime_dependency('aws-sdk-kms', '~> 1')
  s.add_runtime_dependency('aws-sdk-dynamodb', '~> 1')
end

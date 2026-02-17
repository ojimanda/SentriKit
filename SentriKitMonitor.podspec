Pod::Spec.new do |s|
  s.name          = 'SentriKitMonitor'
  s.version       = '0.1.0'
  s.summary       = 'Realtime monitoring SDK for iOS risk/session signals.'
  s.homepage      = 'https://example.com/sentrikit-monitor'
  s.license       = { :type => 'MIT' }
  s.author        = { 'Team' => 'team@example.com' }
  s.platform      = :ios, '13.0'
  s.swift_version = '5.9'
  s.source        = { :git => 'https://example.com/repo.git', :tag => s.version.to_s }
  s.source_files  = 'SentriKit/**/*.{swift}'
end

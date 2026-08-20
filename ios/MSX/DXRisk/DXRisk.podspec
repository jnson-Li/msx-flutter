Pod::Spec.new do |s|
  s.name             = 'DXRisk'
  s.version          = '1.0.0'
  s.summary          = 'DXRisk Framework'
  s.description      = 'DXRisk XCFramework'
  s.homepage         = 'https://example.com'
  s.license          = { :type => 'MIT' }
  s.author           = { 'Author' => 'author@example.com' }
  s.platform         = :ios, '13.0'
  s.source           = { :path => '.' }

  s.vendored_frameworks = 'DXRisk.xcframework'
end

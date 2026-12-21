#!/usr/bin/env ruby

require "fileutils"
require "xcodeproj"

native_root = File.expand_path("..", __dir__)
project_path = File.join(native_root, "ToneTrainer.xcodeproj")
workspace_path = File.join(native_root, "ToneTrainer.xcworkspace")

FileUtils.rm_rf(project_path)
FileUtils.rm_rf(workspace_path)

project = Xcodeproj::Project.new(project_path)
project.root_object.development_region = "de"
project.root_object.known_regions = %w[de en Base]

source_files = Dir.glob(
  File.join(native_root, "Apps/ToneTrainerApp/*.swift")
).sort.map do |path|
  name = File.basename(path)
  project.main_group.new_file("Apps/ToneTrainerApp/#{name}")
end

test_suites = {
  "PracticeDomainTests" => %w[PracticeDomain],
  "InstrumentProfilesTests" => %w[InstrumentProfiles PracticeDomain],
  "AudioEngineTests" => %w[AudioEngine],
  "SignalAnalysisTests" => %w[
    SignalAnalysis
    AudioEngine
    InstrumentProfiles
    PracticeDomain
  ],
  "PracticeEngineTests" => %w[PracticeEngine PracticeDomain SignalAnalysis AudioEngine Persistence],
  "PersistenceTests" => %w[Persistence PracticeDomain],
}.transform_values.with_index do |dependencies, index|
  suite_name = {
    0 => "PracticeDomainTests",
    1 => "InstrumentProfilesTests",
    2 => "AudioEngineTests",
    3 => "SignalAnalysisTests",
    4 => "PracticeEngineTests",
    5 => "PersistenceTests",
  }.fetch(index)
  files = Dir.glob(
    File.join(
      native_root,
      "Packages/ToneTrainerCore/Tests/#{suite_name}/*.swift"
    )
  ).sort.map do |path|
    relative_path = path.delete_prefix("#{native_root}/")
    project.main_group.new_file(relative_path)
  end
  { dependencies: dependencies, files: files }
end

package_reference = project.new(
  Xcodeproj::Project::Object::XCLocalSwiftPackageReference
)
package_reference.relative_path = "Packages/ToneTrainerCore"
project.root_object.package_references << package_reference

products = %w[
  PracticeDomain
  InstrumentProfiles
  AudioEngine
  SignalAnalysis
  PracticeEngine
  Persistence
  DesignSystem
]

def configure_target(
  project:,
  package_reference:,
  products:,
  source_files:,
  name:,
  platform:,
  deployment_target:,
  bundle_id:,
  entitlements:
)
  target = project.new_target(
    :application,
    name,
    platform,
    deployment_target
  )
  target.add_file_references(source_files)

  products.each do |product_name|
    dependency = project.new(
      Xcodeproj::Project::Object::XCSwiftPackageProductDependency
    )
    dependency.package = package_reference
    dependency.product_name = product_name
    target.package_product_dependencies << dependency

    build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
    build_file.product_ref = dependency
    target.frameworks_build_phase.files << build_file
  end

  target.build_configurations.each do |configuration|
    settings = configuration.build_settings
    settings["PRODUCT_BUNDLE_IDENTIFIER"] = bundle_id
    settings["PRODUCT_NAME"] = "ToneTrainer"
    settings["SWIFT_VERSION"] = "6.0"
    settings["SWIFT_STRICT_CONCURRENCY"] = "complete"
    settings["GENERATE_INFOPLIST_FILE"] = "YES"
    settings["INFOPLIST_KEY_CFBundleDisplayName"] = "ToneTrainer"
    settings["INFOPLIST_KEY_NSMicrophoneUsageDescription"] =
      "ToneTrainer listens while you practice to provide pitch and stability feedback."
    settings["CODE_SIGN_ENTITLEMENTS"] = entitlements
    settings["CODE_SIGN_STYLE"] = "Automatic"
    settings["ENABLE_USER_SCRIPT_SANDBOXING"] = "YES"
  end

  target
end

def configure_test_target(
  project:,
  package_reference:,
  products:,
  source_files:,
  name:,
  platform:,
  deployment_target:,
  bundle_id:,
  app_target:,
  test_host:
)
  target = project.new_target(
    :unit_test_bundle,
    name,
    platform,
    deployment_target
  )
  target.add_file_references(source_files)
  target.add_dependency(app_target)

  products.each do |product_name|
    dependency = project.new(
      Xcodeproj::Project::Object::XCSwiftPackageProductDependency
    )
    dependency.package = package_reference
    dependency.product_name = product_name
    target.package_product_dependencies << dependency

    build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
    build_file.product_ref = dependency
    target.frameworks_build_phase.files << build_file
  end

  target.build_configurations.each do |configuration|
    settings = configuration.build_settings
    settings["PRODUCT_BUNDLE_IDENTIFIER"] = bundle_id
    settings["SWIFT_VERSION"] = "6.0"
    settings["SWIFT_STRICT_CONCURRENCY"] = "complete"
    settings["GENERATE_INFOPLIST_FILE"] = "YES"
    settings["CODE_SIGN_STYLE"] = "Automatic"
    settings["TEST_HOST"] = test_host
    settings["BUNDLE_LOADER"] = "$(TEST_HOST)"
  end

  target
end

ios_target = configure_target(
  project: project,
  package_reference: package_reference,
  products: products,
  source_files: source_files,
  name: "ToneTrainer",
  platform: :ios,
  deployment_target: "18.0",
  bundle_id: "de.tonetrainer.app",
  entitlements: "Apps/ToneTrainerApp/ToneTrainer-iOS.entitlements"
)
ios_target.build_configurations.each do |configuration|
  configuration.build_settings["TARGETED_DEVICE_FAMILY"] = "1,2"
  configuration.build_settings["SUPPORTS_MACCATALYST"] = "NO"
end

ios_test_targets = test_suites.map do |suite_name, suite|
  configure_test_target(
    project: project,
    package_reference: package_reference,
    products: suite[:dependencies],
    source_files: suite[:files],
    name: "ToneTrainer#{suite_name}",
    platform: :ios,
    deployment_target: "18.0",
    bundle_id: "de.tonetrainer.app.tests.#{suite_name.downcase}",
    app_target: ios_target,
    test_host: "$(BUILT_PRODUCTS_DIR)/ToneTrainer.app/ToneTrainer"
  )
end

macos_target = configure_target(
  project: project,
  package_reference: package_reference,
  products: products,
  source_files: source_files,
  name: "ToneTrainerMac",
  platform: :osx,
  deployment_target: "15.0",
  bundle_id: "de.tonetrainer.app.macos",
  entitlements: "Apps/ToneTrainerApp/ToneTrainer-macOS.entitlements"
)
macos_target.build_configurations.each do |configuration|
  configuration.build_settings["INFOPLIST_KEY_LSApplicationCategoryType"] =
    "public.app-category.music"
end

macos_test_targets = test_suites.map do |suite_name, suite|
  configure_test_target(
    project: project,
    package_reference: package_reference,
    products: suite[:dependencies],
    source_files: suite[:files],
    name: "ToneTrainerMac#{suite_name}",
    platform: :osx,
    deployment_target: "15.0",
    bundle_id: "de.tonetrainer.app.macos.tests.#{suite_name.downcase}",
    app_target: macos_target,
    test_host: "$(BUILT_PRODUCTS_DIR)/ToneTrainer.app/Contents/MacOS/ToneTrainer"
  )
end

project.save

ios_scheme = Xcodeproj::XCScheme.new
ios_scheme.add_build_target(ios_target)
ios_scheme.set_launch_target(ios_target)
ios_test_targets.each { |target| ios_scheme.add_test_target(target) }
ios_scheme.save_as(project_path, "ToneTrainer", true)

macos_scheme = Xcodeproj::XCScheme.new
macos_scheme.add_build_target(macos_target)
macos_scheme.set_launch_target(macos_target)
macos_test_targets.each { |target| macos_scheme.add_test_target(target) }
macos_scheme.save_as(project_path, "ToneTrainerMac", true)

FileUtils.mkdir_p(workspace_path)
File.write(
  File.join(workspace_path, "contents.xcworkspacedata"),
  <<~XML
    <?xml version="1.0" encoding="UTF-8"?>
    <Workspace version="1.0">
      <FileRef location="group:ToneTrainer.xcodeproj"/>
    </Workspace>
  XML
)

puts "Generated #{project_path}"
puts "Generated #{workspace_path}"

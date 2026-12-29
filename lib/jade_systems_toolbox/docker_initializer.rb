# frozen_string_literal: true

module JadeSystemsToolbox
  class DockerInitializer
    def initialize(
      compose_file: nil,
      database: nil,
      ruby_version: nil,
      distro_version: nil,
      end_to_end_tool: nil,
      rails: true,
      force: nil
    )
      database = database.to_s.downcase.strip
      @database = database unless %w[false none nil ""].include?(database)
      @ruby_version = ruby_version&.downcase&.strip
      @distro_version = distro_version&.downcase&.strip
      @end_to_end_tool = end_to_end_tool&.downcase&.strip
      @rails = rails
      @force = force

      if !rails && ((!database.nil? && !database.empty?) || !end_to_end_tool.nil?)
        raise StandardError, "Non-Rails app can't (yet) have database or end-to-end-tool."
      end
    end

    def compose_file_path
      if rails
        base_dir = [ "rails-app", database ].compact.join("-")
      else
        base_dir = "ruby-app"
      end
      Pathname("compose-files").join(*([ base_dir, end_to_end_tool, "compose.yml" ].compact))
    end

    def get_and_save_compose_files
      compose_file = Http.get_file(url: Http.url(path: compose_file_path))
      customize_compose_file!(compose_file)
      return false unless write_compose_file("compose.yml", compose_file)

      case Gem::Platform.local.os
      when "linux"
        compose_override_file = Http.get_file(url: Http.url(path: "compose-files/Linux/compose.override.yml"))
        false unless write_compose_file("compose.override.yml", compose_override_file)
      end

      true
    end

    def customize_compose_file!(base_file)
      unless ruby_version.nil?
        parts = base_file.match(/(.*)(\$\{RUBY_VERSION:-)(\d+\.\d+)(\})(.*)/m)
        base_file = parts[1] + ruby_version + parts[5]
      end
      base_file.gsub!("${DISTRO_VERSION:-trixie}", distro_version) unless distro_version.nil?
      base_file
    end

    def write_compose_file(file_name, contents)
      if File.exist?(file_name) && !force
        print "#{file_name} exists. Overwrite [y/N]? "
        response = $stdin.gets&.chomp&.downcase

        return false unless [ "y", "yes" ].include?(response)
      end

      File.write(file_name, contents)
    end

    private

    attr_reader :database
    attr_reader :distro_version
    attr_reader :end_to_end_tool
    attr_reader :force
    attr_reader :rails
    attr_reader :ruby_version
  end
end

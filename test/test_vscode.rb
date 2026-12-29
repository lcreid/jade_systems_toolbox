# frozen_string_literal: true

require "test_helper"

module JadeSystemsToolbox
  class TestVscode < Minitest::Test
    def setup
      @temp_dir = Dir.mktmpdir("test_dir")
    end
    attr_reader :temp_dir

    def teardown
      FileUtils.rm_rf(temp_dir) if Dir.exist?(temp_dir)
    end

    def test_write_to_non_existent_settings_file
      Dir.chdir(temp_dir) do
        Vscode.new.write_settings_json

        expected = <<~SETTINGS.strip
          {
            "window.title": "#{Pathname.pwd.basename}"
          }
        SETTINGS
        assert_equal expected, File.read("./.vscode/settings.json")
      end
    end

    def test_write_to_empty_settings_file
      Dir.chdir(temp_dir) do
        FileUtils.mkdir(".vscode")
        FileUtils.touch("./.vscode/settings.json")

        assert_output("./.vscode/settings.json exists. Some settings may change. Continue [y/N]? ") do
          $stdin.stub :gets, "yes\n" do
            Vscode.new.write_settings_json
          end
        end

        expected = <<~SETTINGS.strip
          {
            "window.title": "#{Pathname.pwd.basename}"
          }
        SETTINGS
        assert_equal expected, File.read("./.vscode/settings.json")
      end
    end

    def test_write_to_populated_settings_file
      Dir.chdir(temp_dir) do
        FileUtils.mkdir(".vscode")
        File.write("./.vscode/settings.json", <<~SETTINGS) do
          { "bogon": "bogon" }
          SETTINGS
        end

        assert_output("./.vscode/settings.json exists. Some settings may change. Continue [y/N]? ") do
          $stdin.stub :gets, "Y\n" do
            Vscode.new.write_settings_json
          end
        end


        expected = <<~SETTINGS.strip
          {
            "bogon": "bogon",
            "window.title": "#{Pathname.pwd.basename}"
          }
        SETTINGS

        assert_equal expected, File.read("./.vscode/settings.json")
      end
    end

    def test_write_to_populated_settings_file_with_window_title
      Dir.chdir(temp_dir) do
        FileUtils.mkdir(".vscode")
        File.write("./.vscode/settings.json", <<~SETTINGS) do
          {
            "window.title": "notgon",
            "bogon": "bogon"
          }
          SETTINGS
        end

        assert_output("./.vscode/settings.json exists. Some settings may change. Continue [y/N]? ") do
          $stdin.stub :gets, "YES\n" do
            Vscode.new.write_settings_json
          end
        end

        expected = <<~SETTINGS.strip
          {
            "window.title": "#{Pathname.pwd.basename}",
            "bogon": "bogon"
          }
        SETTINGS

        assert_equal expected, File.read("./.vscode/settings.json")
      end
    end

    # The above aren't really needed, because we know we'll have
    # the template file for settings.json.

    def test_get_and_write_devcontainer_file
      Dir.chdir(temp_dir) do
        Vscode.new.write_devcontainer_json

        assert Pathname("./.devcontainer.json").exist?
      end
    end

    def test_get_and_write_extensions_file
      Dir.chdir(temp_dir) do
        Vscode.new.write_extensions_json

        assert Pathname("./.vscode/extensions.json").exist?
      end
    end

    def test_get_and_write_settings_file
      Dir.chdir(temp_dir) do
        Vscode.new.get_and_write_settings_json

        settings = Pathname("./.vscode/settings.json")
        assert settings.exist?
        assert_equal "#{Pathname.pwd.basename}", JSON.parse(settings.read)["window.title"]
      end
    end

    def test_get_and_dont_write_devcontainer_file
      Dir.chdir(temp_dir) do
        path = Pathname(".devcontainer.json")

        path.write("")

        assert_output("#{path} exists. Some settings may change. Continue [y/N]? ") do
          $stdin.stub :gets, "\n" do
            Vscode.new.write_devcontainer_json
          end
        end

        assert path.empty?
      end
    end

    def test_get_and_dont_write_extensions_file
      Dir.chdir(temp_dir) do
        path = Pathname("./.vscode/extensions.json")

        make_vscode_directory
        path.write("")

        assert_output("#{path} exists. Some settings may change. Continue [y/N]? ") do
          $stdin.stub :gets, "\n" do
            Vscode.new.write_extensions_json
          end
        end

        assert path.empty?
      end
    end

    def test_get_and_dont_write_settings_file
      Dir.chdir(temp_dir) do
        settings = Pathname("./.vscode/settings.json")

        make_vscode_directory
        settings.write("")

        assert_output("#{settings} exists. Some settings may change. Continue [y/N]? ") do
          $stdin.stub :gets, "\n" do
            Vscode.new.get_and_write_settings_json
          end
        end

        assert settings.empty?
      end
    end

    def test_get_and_force_write_devcontainer_file
      Dir.chdir(temp_dir) do
        path = Pathname(".devcontainer.json")

        path.write("")

        assert_silent do
          $stdin.stub :gets, "\n" do
            Vscode.new(force: true).write_devcontainer_json
          end
        end

        refute path.empty?
      end
    end

    def test_get_and_force_write_extensions_file
      Dir.chdir(temp_dir) do
        path = Pathname("./.vscode/extensions.json")

        make_vscode_directory
        path.write("")

        assert_silent do
          $stdin.stub :gets, "\n" do
            Vscode.new(force: true).write_extensions_json
          end
        end

        refute path.empty?
      end
    end

    def test_get_and_force_write_settings_file
      Dir.chdir(temp_dir) do
        settings = Pathname("./.vscode/settings.json")

        make_vscode_directory
        settings.write("")

        assert_silent do
          $stdin.stub :gets, "\n" do
            Vscode.new(force: true).get_and_write_settings_json
          end
        end

        refute settings.empty?
      end
    end

    private

    def make_vscode_directory
      vscode_directory = Pathname(temp_dir).join(".vscode")
      vscode_directory.mkdir unless vscode_directory.exist?
    end
  end
end

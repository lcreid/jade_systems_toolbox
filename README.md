# Jade Systems' Toolbox

This gem installs a program to help do container-based Ruby development with VScode. It provides functions to:

* Prepare a directory for development in containers, including some files to configure VScode.
* Start the container(s).
* Open VScode on the code in the container.
* Open a browser window on the application-under-development's web server.
* Open a terminal session on the application container.
* Show mapping of container ports to the ports on your host (laptop, development machine).

[At the moment, this gem has been tested on native Ubuntu and Ubuntu in WSL (surprisingly, there were a few small differences that had to be handled). In theory, it will do the job for Windows, Macos, and Linux. Feel free to raise issues if it doesn't.]

One of many things this gem _doesn't_ do is impose a Ruby code style on you. The recommended extensions installed by the `init` command include formatting and linting using RuboCop, but you'll get the default RuboCop rules, or the rules from whatever other RuboCop gem you might use (e.g. https://github.com/rails/rubocop-rails-omakase, or https://github.com/standardrb/standard).

## Installation

Don't install this gem in your application's `Gemfile`. It's meant to be a tool available everywhere on your device. Install the gem by executing:

```bash
gem install --user-install jade_systems_toolbox
```

(If you know what the implications are of _not_ putting `--user-install`, you can install the gem without it.)

## Usage

### Summary

```terminal
Commands:
  tool down -- [COMPOSE_ARGS] # docker compose down. Deletes the container. You probably want stop.
  tool edit                   # devcontainer open
  tool exec COMMAND [ARGS]    # Run a command in the container and exit
  tool help [COMMAND]         # Describe available commands or one specific command
  tool init                   # Initialize compose files and devcontainer.json
  tool initialize_docker      # Initialize compose files
  tool initialize_vscode      # Initialize devcontainer.json for vscode
  tool open                   # Open a page on the services's first port or specified port
  tool port [CONTAINER_PORT]  # Get the host port for the CONTAINER_PORT's container port CONTAINER_PORT
  tool ports                  # Get the host ports for the container ports defined in `compose.yml`
  tool server [COMMAND]       # Run the server in the container
  tool start [COMPOSE_ARGS]   # docker compose up -d (aliased as `up`)
  tool stop                   # Stop the service(s) but preserve the container(s)
  tool terminal               # Run a shell in the container
  tool tree                   # Print a tree of all available commands
  tool version                # Show the version number of the tool.

Options:
  -v, [--verbose], [--no-verbose], [--skip-verbose]
                                                     # Default: false
```

### Tutorial

The broad steps to start a brand new project are:

1. Create a directory for the project, and change directory into the new directory.
1. Decide which container(s) you want to use.
1. Initialize the container(s).
1. Start the container(s).
1. Open a terminal session and create the application (e.g. `rails new` if you're doing a Rails project.)
1. Run the editor and otherwise do what you need to do to create your project.
1. When the web server is ready to run (if you're developing a web app), run the server.
1. Open a browser window to the web server.
1. When you're done, stop the containers.
1. If you need to delete the containers, down tools.

#### The Project Directory

If you're starting a brand new project (replace "project" with the name you want for the directory):

```bash
mkdir project && cd project
```

If you want to convert an existing project to use container-based development using this tool, change into the directory (replace "project" with the name you want for the directory):

```bash
cd project
```

Be aware that in the "Initialize Containers" step, you're going to overwrite any existing existing `.devcontainer.json`, `compose.yml`, and `compose.override.yml` you have in your project directory.


#### Choose Containers

`tool` can install `compose.yml` for Rails development with SQLite, or Postgres, or MySQL, or MariaDB. You can also choose the Ruby version.
[Coming soon: Install a compose file from any URL, and/or choose any image as the base.]

The default intialization command gives you a `compose.yml` for a SQLite database, on the most recent stable version of Debian, with the most recent version of Ruby:

```bash
tool init
```

The initialization installs (or overwrites, if they exist):

* A `compose.yml` file for Rails development with a SQLite database, using the latest released version of Ruby,
and the latest stable version of Debian.
(Give or take. We don't track the releases so closely. Raise and issue if you need an upgrade.)
* On Linux, a `compose.override.yml` file.
* A `.devcontainer.json` file, so VScode can edit without the context of the container.
* `.vscode/settings.json` and `.vscode/extensions.json` so developers have a consistent experience in VScode (mostly linting and autoformatting).

You can change some of the defaults. To choose another database:

```bash
tool init --database postgres
```

The choices are `mariadb`, `mysql`, `postgres`, and `sqlite`.

To choose a different ruby version and Debian version:

```bash
tool init --ruby-version 3.2 --distro-version bullseye
```

A fairly common variant is to get a `compose.yml` that also has a Playwright container, for end-to-end system testing with a headless browser:

```bash
tool init --end-to-end-tool playwright
```

You can choose a currently supported Ruby version, and a Debian version that supports that Ruby version, from the containers built by https://github.com/lcreid/docker.

You're free to modify the `compose.yml` (and `compose.override.yml` on Linux). Note that if you run `tool init` again, it will overwrite your changes.

#### Projects With Databases

The `compose.yml` files installed by `tool init --database <database>` define environment variables for the username and password for the database.
If you have an existing project with a database configuration, you must either:

- Change the database configuraton in your application to use the environment variables.
- Change the database user name and password in `compose.yml` to match what you've defined in your application.

It's important that you do this before the first time you run `tool start`. If you don't, you'll have to do:

```
docker volume rm <database volume name for the project>
```

`docker volume ls` will show you all volumes. You should be able to figure out which one you need to remove from that list.

#### Start the Containers

```bash
tool start
```

This takes a while to run, the first time you run it when the image isn't already downloaded to your computer.

You can add additional Docker Compose arguments to the command line. For example:

```bash
tool start --remove-orphans
```

If any of the Docker Compose arguments are the same as any of `tool`'s arguments,
separate the `start` command from the rest of the command line with `--`,
like this: `tool start -- -v`.

#### Open a Terminal Session

```bash
tool terminal
```

This connects to the `web` service defined in the `compose.yml` file. If you want to connect to another service:

```bash
tool terminal --service mysql
```

Set some environment variables in the container (the `docker compose --env` flag):

```bash
tool terminal -e RAILS_ENV=test
```

`tool terminal` supports the `--mapping` argument as described under [Run the Server](run-the-server).

#### Start VScode

```bash
tool edit
```

#### Run the Server

```bash
tool server
```

By default, the container has environment variables set for port mapping.
The container environment will have variables named `HOST_PORT_xxxx`,
and `xxxx` is the container port (e.g. 3000).
The _value_ of each environment variable
is the host's port number that the container port is mapped to.

If you don't want the mapping, you can turn it off:

```bash
tool server --no-mapping
```

This runs `bin/dev`. To run something else, e.g. a bare Puma so you can debug it:

```bash
tool server bin/rails s -b 0.0.0.0
```

If you have other services running servers, or the server is in a sub-directory of your project:

```bash
tool server --work-dir test/app --service monitor
```

To terminate the server, type Control-C.

`tool server` supports the `--env` argument as described under [Open a Terminal Session](open-a-terminal-session).

#### Open a Browser Window

To connect to the server running on service `web` on port 3000:

```bash
tool open
```

If the server is listening on a different port:

```bash
tool open --container-port 5990
```

As usual, if the server is running in a different service:

```bash
tool open --service monitor
```

If you want to connect to a path other than `/`:

```bash
tool open --path letter_opener
```

#### Stop the Containers

```bash
tool stop
```

You can add additional Docker Compose arguments to the command line. For example:

```bash
tool stop --remove-orphans
```

If any of the Docker Compose arguments are the same as any of `tool`'s arguments,
separate the `exec` command from the rest of the command line with `--`,
like this: `tool stop -- -v`.

#### Run a Single Command in a Container

```bash
tool exec ls -l ..
```

Some things to watch for:

- If any of the Docker Compose arguments are the same as any of `tool`'s arguments,
separate the `exec` command from the rest of the command line with `--`,
like this: `tool exec -- ls -l -t ..`.
- The shell on the host processes the command line,
so you need to quote or escape the command if you want variable expansion
and other shell features to happen in the container.
For example: `tool exec ls -l '$HOME'` to show the home directory in the container, not your home directory
(which probably doesn't exist in the container).

#### Bring Down the Containers

This destroys the containers, which will likely destroy all your gems.

```bash
tool down
```

You can add additional Docker Compose arguments to the command line. For example: NOTE THAT THE FOLLOWING COMMAND IS VERY DESTRUCTIVE. It destroys the volume where you might have your development and test databases, or other important data:

```bash
tool down --volumes --remove-orphans
```

If any of the Docker Compose arguments are the same as any of `tool`'s arguments,
separate the `exec` command from the rest of the command line with `--`,
like this: `tool down -- -v`.

Skip the confirmation mesage with:

```bash
tool down --force
```

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake test` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To test locally without installing, run the executable like this:

```bash
ruby -I lib exe/tool [COMMAND]
```

To run in another directory, use the path from the directory you're in, to the directory where you checked out the gem's code. For example:

```bash
ruby -I ../jade_systems_toolbox/lib ../jade_systems_toolbox/exe/tool [COMMAND]
```

To install this gem onto your local machine, build it: `gem build jade_systems_toolbox.gemspec`, and install it: `gem install -l jade_systems_toolbox-0.2.0.gem`. (Change the version number to match the current version number.)

## Release

To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/lcreid/jade_systems_toolbox. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [code of conduct](https://github.com/lcreid/jade_systems_toolbox/blob/main/CODE_OF_CONDUCT.md).

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the JadeSystemsToolbox project's codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/lcreid/jade_systems_toolbox/blob/main/CODE_OF_CONDUCT.md).

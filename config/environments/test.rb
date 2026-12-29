# The test environment is used exclusively to run your application's
# test suite. You never need to work with it otherwise. Remember that
# your test database is "scratch space" for the test suite and is wiped
# and recreated between test runs. Don't rely on the data there!

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Where the logs go. Rails Semantic Logger creates the appenders listed here in place of its default
  # ones, so change this block to send them elsewhere. Each line takes the arguments of
  # SemanticLogger.add_appender (see https://logger.reidmorrison.com/appenders.html), and its method
  # says when the appender is created:
  #   add:         always
  #   add_server:  only when serving: `rails server` where Rails logs to stdout (in development unless
  #                daemonized, or with --log-to-stdout), Sidekiq, a Delayed Job worker that prints to
  #                stdout, or a server whose config.ru calls RailsSemanticLogger.add_server_appenders
  #   add_console: only inside `rails console`
  config.rails_semantic_logger.appenders do |appenders|
    # log/<environment>.log, or config.paths["log"] when the application sets it
    appenders.add(file_name: RailsSemanticLogger.default_log_file_name(config),
                  formatter: { color: { ap: { multiline: false } } })
    appenders.add_server(io: $stdout, formatter: :color)
    appenders.add_console(io: $stderr, formatter: :color)
  end

  # While tests run files are not watched, reloading is not necessary.
  config.enable_reloading = false

  # Eager loading loads your entire application. When running a single test locally,
  # this is usually not necessary, and can slow down your test suite. However, it's
  # recommended that you enable it in continuous integration systems to ensure eager
  # loading is working properly before deploying your code.
  config.eager_load = ENV["CI"].present?

  # Configure public file server for tests with cache-control for performance.
  config.public_file_server.headers = { "cache-control" => "public, max-age=3600" }

  # Show full error reports.
  config.consider_all_requests_local = true
  config.cache_store = :memory_store

  # Render exception templates for rescuable exceptions and raise for other exceptions.
  config.action_dispatch.show_exceptions = :rescuable

  # Disable request forgery protection in test environment.
  config.action_controller.allow_forgery_protection = false

  # Store uploaded files on the local file system in a temporary directory.
  config.active_storage.service = :test

  # Print deprecation notices to the stderr.
  config.active_support.deprecation = :stderr

  # Raises error for missing translations.
  # config.i18n.raise_on_missing_translations = true

  # Annotate rendered view with file names.
  # config.action_view.annotate_rendered_view_with_filenames = true

  # Raise error when a before_action's only/except options reference missing actions.
  config.action_controller.raise_on_missing_callback_actions = true
end

require "active_support/core_ext/integer/time"

Rails.application.configure do # Semantic logging for integration with Kibana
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
    # appenders.add(file_name: RailsSemanticLogger.default_log_file_name(config), formatter: {color: {ap: {multiline: false}}})
    # Standard output, where the environment's Rails logger wrote
    appenders.add(io: $stdout, formatter: :default)
    # appenders.add_server(io: $stdout, formatter: :color)
    # appenders.add_console(io: $stderr, formatter: :color)

    # Or replace the lines above with one of these:
    #
    # A. Containers (Docker, Kubernetes): JSON on stdout, one line per entry, and no log file.
    #   appenders.add(io: $stdout, formatter: :json)
    #
    # B. Readable text on stdout, plus the logs and metrics over OTLP to an OpenTelemetry Collector
    #    or agent, at OTEL_EXPORTER_OTLP_ENDPOINT, http://localhost:4318 by default.
    #   appenders.add(io: $stdout, formatter: :default)
    #   appenders.add(appender: :otlp)
    #   appenders.add(metric: :otlp)
  end

  config.log_level = :info                                # Or :warn, or :error
  config.log_format = :json                               # For parsing in Logit
  config.active_record.logger = nil                       # Don't log SQL

  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :local

  # Assume all access to the app is happening through a SSL-terminating reverse proxy.
  config.assume_ssl = true

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  config.force_ssl = true

  # Skip http-to-https redirect for the default health check endpoint.
  # config.ssl_options = { redirect: { exclude: ->(request) { request.path == "/up" } } }

  # Tag every log entry with the current request id.
  config.log_tags = [:request_id]

  # Change to "debug" to log everything (including potentially personally-identifiable information!)
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = "/healthcheck"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # Replace the default in-process memory cache store with a durable alternative.
  # config.cache_store = :mem_cache_store

  # Replace the default in-process and non-durable queuing backend for Active Job.
  config.active_job.queue_adapter = :solid_queue

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [:id]

  # Enable DNS rebinding protection and other `Host` header attacks.
  # config.hosts = [
  #   "example.com",     # Allow requests from example.com
  #   /.*\.example\.com/ # Allow requests from subdomains like `www.example.com`
  # ]
  #
  # Skip DNS rebinding protection for the default health check endpoint.
  # config.host_authorization = { exclude: ->(request) { request.path == "/up" } }
end

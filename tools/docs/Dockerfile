# Local blog preview: Jekyll with the gems baked into the image so the container starts quickly.
# Build context is the repo root (only the Gemfile is copied in); the site is bind-mounted at /site.
# Gems live outside the mounted site, so nothing is written back into the working tree.
FROM ruby:3.3-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends build-essential git libssl-dev zlib1g-dev pkg-config \
 && apt-get clean
WORKDIR /opt/gems
COPY Gemfile ./
RUN bundle install
ENV BUNDLE_GEMFILE=/opt/gems/Gemfile
WORKDIR /site
EXPOSE 4000
CMD ["bundle", "exec", "jekyll", "serve", "-s", "/site", "-d", "/tmp/_site", \
     "-H", "0.0.0.0", "-P", "4000", "--watch", "--force_polling"]

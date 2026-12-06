# personal blog — developer tasks
.PHONY: serve docs-image stop

DOCS_DOCKER_NAME := blog-docs
# Host port 4001 (the sibling libre-tr8s preview owns 4000); the container still serves on 4000.
DOCS_DOCKER_PORT := 4001
# The image is tagged with a hash of what goes into it, so it rebuilds only when the
# Dockerfile or Gemfile change.
DOCS_IMAGE := blog-docs:$(shell cat Gemfile tools/docs/Dockerfile | shasum | cut -c1-8)

## docs-image: build the preview image if it does not exist yet (cached afterwards)
docs-image:
	@docker image inspect $(DOCS_IMAGE) >/dev/null 2>&1 || docker build -t $(DOCS_IMAGE) -f tools/docs/Dockerfile .

## serve: live blog preview at http://localhost:$(DOCS_DOCKER_PORT) — Ctrl-C to stop
serve: docs-image
	docker run --rm $$([ -t 0 ] && echo -it) --name $(DOCS_DOCKER_NAME) -p $(DOCS_DOCKER_PORT):4000 \
	  -v "$(CURDIR)":/site $(DOCS_IMAGE)

## stop: stop a stray detached preview container
stop:
	-docker rm -f $(DOCS_DOCKER_NAME)

# Breakpad Go Server Makefile

# Variables
BINARY_NAME=breakpad-server
BUILD_DIR=build
VERSION=1.0.0
COMMIT=$(shell git rev-parse --short HEAD 2>/dev/null || echo "unknown")
BUILD_TIME=$(shell date -u '+%Y-%m-%d_%H:%M:%S')

# Go parameters
GOCMD=go
GOBUILD=$(GOCMD) build
GOCLEAN=$(GOCMD) clean
GOTEST=$(GOCMD) test
GOGET=$(GOCMD) get
GOMOD=$(GOCMD) mod

# Build flags
LDFLAGS=-ldflags "-X main.version=$(VERSION) -X main.commit=$(COMMIT) -X main.buildTime=$(BUILD_TIME)"

.PHONY: all build clean test deps help

all: clean deps build

# Build the application
build:
	@echo "Building $(BINARY_NAME)..."
	@mkdir -p $(BUILD_DIR)
	CGO_ENABLED=1 $(GOBUILD) $(LDFLAGS) -o $(BUILD_DIR)/$(BINARY_NAME) ./cmd

# Build for multiple platforms
build-all: build-linux build-darwin build-windows

build-linux:
	@echo "Building for Linux..."
	@mkdir -p $(BUILD_DIR)
	CGO_ENABLED=1 GOOS=linux GOARCH=amd64 $(GOBUILD) $(LDFLAGS) -o $(BUILD_DIR)/$(BINARY_NAME)-linux-amd64 ./cmd

build-darwin:
	@echo "Building for macOS..."
	@mkdir -p $(BUILD_DIR)
	CGO_ENABLED=1 GOOS=darwin GOARCH=amd64 $(GOBUILD) $(LDFLAGS) -o $(BUILD_DIR)/$(BINARY_NAME)-darwin-amd64 ./cmd
	CGO_ENABLED=1 GOOS=darwin GOARCH=arm64 $(GOBUILD) $(LDFLAGS) -o $(BUILD_DIR)/$(BINARY_NAME)-darwin-arm64 ./cmd

build-windows:
	@echo "Building for Windows..."
	@mkdir -p $(BUILD_DIR)
	CGO_ENABLED=1 GOOS=windows GOARCH=amd64 $(GOBUILD) $(LDFLAGS) -o $(BUILD_DIR)/$(BINARY_NAME)-windows-amd64.exe ./cmd

# Build static binary (for Docker/containers)
build-static:
	@echo "Building static binary..."
	@mkdir -p $(BUILD_DIR)
	CGO_ENABLED=1 $(GOBUILD) $(LDFLAGS) -a -installsuffix cgo -tags netgo -ldflags '-w -extldflags "-static"' -o $(BUILD_DIR)/$(BINARY_NAME)-static ./cmd

# Install dependencies
deps:
	@echo "Installing dependencies..."
	$(GOMOD) download
	$(GOMOD) tidy

# Run tests
test:
	@echo "Running tests..."
	$(GOTEST) -v ./...

# Clean build artifacts
clean:
	@echo "Cleaning..."
	$(GOCLEAN)
	rm -rf $(BUILD_DIR)

# Run the application locally
run:
	@echo "Running $(BINARY_NAME)..."
	$(GOCMD) run ./cmd

# Run with debug enabled
run-debug:
	@echo "Running $(BINARY_NAME) in debug mode..."
	$(GOCMD) run ./cmd --debug

# Install the binary
install: build
	@echo "Installing $(BINARY_NAME)..."
	cp $(BUILD_DIR)/$(BINARY_NAME) /usr/local/bin/

# Create distribution archives
dist: build-all
	@echo "Creating distribution archives..."
	@mkdir -p $(BUILD_DIR)/dist
	tar -czf $(BUILD_DIR)/dist/$(BINARY_NAME)-$(VERSION)-linux-amd64.tar.gz -C $(BUILD_DIR) $(BINARY_NAME)-linux-amd64
	tar -czf $(BUILD_DIR)/dist/$(BINARY_NAME)-$(VERSION)-darwin-amd64.tar.gz -C $(BUILD_DIR) $(BINARY_NAME)-darwin-amd64
	tar -czf $(BUILD_DIR)/dist/$(BINARY_NAME)-$(VERSION)-darwin-arm64.tar.gz -C $(BUILD_DIR) $(BINARY_NAME)-darwin-arm64
	zip -j $(BUILD_DIR)/dist/$(BINARY_NAME)-$(VERSION)-windows-amd64.zip $(BUILD_DIR)/$(BINARY_NAME)-windows-amd64.exe

# Development setup
dev-setup: deps
	@echo "Setting up development environment..."
	@if ! command -v air >/dev/null 2>&1; then \
		echo "Installing air for live reloading..."; \
		$(GOGET) -u github.com/cosmtrek/air; \
	fi

# Live reload for development
dev:
	@echo "Starting development server with live reload..."
	air

# Docker build
docker-build:
	@echo "Building Docker image..."
	docker build -t $(BINARY_NAME):$(VERSION) .
	docker tag $(BINARY_NAME):$(VERSION) $(BINARY_NAME):latest

# Docker run
docker-run:
	@echo "Running Docker container..."
	docker run -p 8080:8080 -v $(PWD)/data:/app/data $(BINARY_NAME):latest

# Show help
help:
	@echo "Available targets:"
	@echo "  build          Build the application"
	@echo "  build-all      Build for all platforms"
	@echo "  build-static   Build static binary"
	@echo "  clean          Clean build artifacts"
	@echo "  deps           Install dependencies"
	@echo "  test           Run tests"
	@echo "  run            Run the application"
	@echo "  run-debug      Run with debug enabled"
	@echo "  install        Install binary to /usr/local/bin"
	@echo "  dist           Create distribution archives"
	@echo "  dev-setup      Setup development environment"
	@echo "  dev            Start development server with live reload"
	@echo "  docker-build   Build Docker image"
	@echo "  docker-run     Run Docker container"
	@echo "  help           Show this help message"
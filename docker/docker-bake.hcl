variable "DOCKER_IMAGE" {
	default = "nginxproxymanager/nginx-full"
}
variable "BASE_TAG" {
	default = "latest"
}
variable "TAG_PREFIX" {
	default = ""
}
variable "OPENRESTY_VERSION" {
	default = "1.31.11.1"
}
variable "NODE_MAJOR" {
	default = "26"
}
variable "LUA_VERSION" {
	default = "5.1.5"
}
variable "LUAROCKS_VERSION" {
	default = "3.13.0"
}
# Registry build cache. Each target has its own tag in this repository, as
# targets sharing a single tag would overwrite each other's cache.
variable "DOCKER_CACHE_REGISTRY" {
	default = "docker.io"
}
variable "DOCKER_CACHE_IMAGE" {
	default = "nginxproxymanager/nginx-full-cache"
}
# Writing the cache requires push access, so it's opt-in. Reading always happens.
variable "DOCKER_CACHE_PUSH" {
	default = false
}

function "cache_from" {
	params = [name]
	result = ["type=registry,ref=${DOCKER_CACHE_REGISTRY}/${DOCKER_CACHE_IMAGE}:${name}"]
}
function "cache_to" {
	params = [name]
	result = DOCKER_CACHE_PUSH ? ["type=registry,ref=${DOCKER_CACHE_REGISTRY}/${DOCKER_CACHE_IMAGE}:${name},mode=max"] : []
}

group "default" {
	targets = ["base", "acmesh", "acmesh-golang", "certbot", "certbot-node"]
}

target "common" {
	platforms = ["linux/amd64", "linux/arm64"]
}

target "base" {
	inherits = ["common"]
	dockerfile = "docker/Dockerfile"
	args = {
		OPENRESTY_VERSION = "${OPENRESTY_VERSION}"
		LUA_VERSION = "${LUA_VERSION}"
		LUAROCKS_VERSION = "${LUAROCKS_VERSION}"
	}
	tags = ["${DOCKER_IMAGE}:${BASE_TAG}"]
	cache-from = cache_from("base")
	cache-to = cache_to("base")
}

target "acmesh" {
	inherits = ["common"]
	dockerfile = "docker/Dockerfile.acmesh"
	contexts = {
		base = "target:base"
	}
	tags = ["${DOCKER_IMAGE}:${TAG_PREFIX}acmesh"]
	cache-from = cache_from("acmesh")
	cache-to = cache_to("acmesh")
}

target "acmesh-golang" {
	inherits = ["common"]
	dockerfile = "docker/Dockerfile.acmesh-golang"
	contexts = {
		acmesh = "target:acmesh"
	}
	tags = ["${DOCKER_IMAGE}:${TAG_PREFIX}acmesh-golang"]
	cache-from = cache_from("acmesh-golang")
	cache-to = cache_to("acmesh-golang")
}

target "certbot" {
	inherits = ["common"]
	dockerfile = "docker/Dockerfile.certbot"
	contexts = {
		base = "target:base"
	}
	tags = ["${DOCKER_IMAGE}:${TAG_PREFIX}certbot"]
	cache-from = cache_from("certbot")
	cache-to = cache_to("certbot")
}

target "certbot-node" {
	inherits = ["common"]
	dockerfile = "docker/Dockerfile.certbot-node"
	contexts = {
		certbot = "target:certbot"
	}
	args = {
		NODE_MAJOR = "${NODE_MAJOR}"
	}
	tags = ["${DOCKER_IMAGE}:${TAG_PREFIX}certbot-node"]
	cache-from = cache_from("certbot-node")
	cache-to = cache_to("certbot-node")
}

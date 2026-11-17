terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

resource "docker_network" "app" {
  name        = "library-net"
}

resource "docker_volume" "pgdata" {
  name = "library-pgdata"
}

resource "docker_image" "postgres" {
  name         = "postgres:16"
  keep_locally = true
}

resource "docker_container" "db" {
  name  = "library-db"
  image = docker_image.postgres.image_id

  env = [
    "POSTGRES_USER=${var.db_user}",
    "POSTGRES_PASSWORD=${var.db_password}",
    "POSTGRES_DB=${var.db_name}",
  ]

  networks_advanced {
    name = docker_network.app.name
  }

  volumes {
    volume_name    = docker_volume.pgdata.name
    container_path = "/var/lib/postgresql/data"
  }

  ports {
    internal = 5432
    external = 5433
  }

  healthcheck {
    test     = ["CMD-SHELL", "pg_isready -U ${var.db_user} -d ${var.db_name}"]
    interval = "3s"
    timeout  = "3s"
    retries  = 20
  }

  wait         = true
  wait_timeout = 60
}

resource "docker_image" "api" {
  name = "library-api:latest"
  build {
    context = "${path.module}/../../app"
  }
}

resource "docker_container" "api" {
  name  = "library-api"
  image = docker_image.api.image_id

  env = [
    "DATABASE_URL=postgresql+psycopg2://${var.db_user}:${var.db_password}@library-db:5432/${var.db_name}",
  ]

  networks_advanced {
    name = docker_network.app.name
  }

  ports {
    internal = 8000
    external = 8000
  }

  depends_on = [docker_container.db]
}
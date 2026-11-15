variable "db_user" {
  type    = string
  default = "app"
}

variable "db_name" {
  type    = string
  default = "mydb"
}

variable "db_password" {
  type      = string
  sensitive = true
}
variable "name" {
  description = "Name of the example service."
  type        = string

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "The service name must not be empty."
  }
}

variable "team" {
  description = "Engineering team that owns the example service."
  type        = string

  validation {
    condition     = contains(["platform-team", "web-team", "data-team"], var.team)
    error_message = "The team must be platform-team, web-team, or data-team."
  }
}

variable "environment" {
  description = "Deployment environment for the example service."
  type        = string

  validation {
    condition     = contains(["staging", "prod"], var.environment)
    error_message = "The environment must be staging or prod."
  }
}

variable "release" {
  description = "Human-readable release identifier used to demonstrate a planned state change."
  type        = string

  validation {
    condition     = length(trimspace(var.release)) > 0
    error_message = "The release identifier must not be empty."
  }
}

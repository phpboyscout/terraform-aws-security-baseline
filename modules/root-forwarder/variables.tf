variable "event_bus_arn" {
  description = "ARN of the default event bus in the Region where the `alerts` module is deployed, e.g. `arn:aws:events:eu-west-2:111122223333:event-bus/default`."
  type        = string

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:events:[a-z0-9-]+:[0-9]{12}:event-bus/default$", var.event_bus_arn))
    error_message = "event_bus_arn must be the ARN of a default event bus."
  }
}

variable "name" {
  description = "Name of the EventBridge rule. The IAM role takes the same name with the Region appended."
  type        = string
  default     = "root-activity-forward"

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]{1,48}$", var.name))
    error_message = "name must be 1-48 letters, digits, dots, hyphens or underscores, so the role name stays within IAM's 64."
  }
}

variable "tags" {
  description = "Tags applied to every taggable resource this module creates."
  type        = map(string)
  default     = {}
}

variable "project" {
  default = "roboshop"
}
variable "environment" {
  default = "dev"
}

variable "zone_name" {
  default = "yefy.shop"
}
variable "component" {
  type        = string
  description = "name of service you want create,and also contains ec2,target_group,auto_scaling,launch template,aws ami"
}
variable "rule_priority" {

}
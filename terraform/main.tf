provider "kubernetes" {
  config_path = pathexpand("~/.kube/config")
}

provider "helm" {
  kubernetes {
    config_path = pathexpand("~/.kube/config")
  }
}

resource "helm_release" "basicservice" {
  name      = "basicservice"
  chart     = "${path.module}/../helm/basicservice"
  namespace = "default"

  values = [
    file("${path.module}/../helm/basicservice/values.yaml")
  ]
}
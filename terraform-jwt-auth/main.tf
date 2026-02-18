module "vcl" {
  source = "./modules/app"
}

terraform {
  backend "remote" {
    organization = "Genero"

    workspaces {
      name = "example-production"
    }
  }
}

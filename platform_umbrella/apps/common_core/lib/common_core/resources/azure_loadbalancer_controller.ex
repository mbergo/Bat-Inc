defmodule CommonCore.Resources.AzureLoadBalancerController do
  @moduledoc false
  use CommonCore.IncludeResource,
    ingress_class: "priv/manifests/azure_load_balancer_controller/ingress_class.yaml"

  use CommonCore.Resources.ResourceGenerator, app_name: "azure-load-balancer-controller"

  import CommonCore.StateSummary.Namespaces

  alias CommonCore.Resources.Builder, as: B
  alias CommonCore.Resources.FilterResource, as: F
  alias CommonCore.StateSummary.Core

  resource(:crd_azure_ingress_class) do
    YamlElixir.read_all_from_string!(get_resource(:ingress_class))
  end

  resource(:cluster_role_binding_azure_load_balancer_controller_rolebinding, _battery, state) do
    namespace = base_namespace(state)

    :cluster_role_binding
    |> B.build_resource()
    |> B.name("azure-load-balancer-controller-rolebinding")
    |> B.role_ref(B.build_cluster_role_ref("azure-load-balancer-controller-role"))
    |> B.subject(B.build_service_account(@app_name, namespace))
  end

  resource(:cluster_role_azure_load_balancer_controller) do
    rules = [
      %{
        "apiGroups" => [""],
        "resources" => ["services", "endpoints", "nodes"],
        "verbs" => ["get", "list", "watch"]
      },
      %{
        "apiGroups" => [""],
        "resources" => ["services/status"],
        "verbs" => ["update", "patch"]
      },
      %{
        "apiGroups" => [""],
        "resources" => ["events"],
        "verbs" => ["create", "patch"]
      },
      %{
        "apiGroups" => ["networking.k8s.io"],
        "resources" => ["ingresses"],
        "verbs" => ["get", "list", "watch"]
      },
      %{
        "apiGroups" => ["networking.k8s.io"],
        "resources" => ["ingresses/status"],
        "verbs" => ["update", "patch"]
      },
      %{
        "apiGroups" => ["networking.k8s.io"],
        "resources" => ["ingressclasses"],
        "verbs" => ["get", "list", "watch"]
      }
    ]

    :cluster_role
    |> B.build_resource()
    |> B.name("azure-load-balancer-controller-role")
    |> B.rules(rules)
  end

  resource(:service_account_azure_load_balancer_controller, battery, state) do
    namespace = base_namespace(state)

    :service_account
    |> B.build_resource()
    |> B.name(@app_name)
    |> B.namespace(namespace)
    |> B.annotation("azure.workload.identity/client-id", battery.config.kubelet_identity_id)
    |> B.label("azure.workload.identity/use", "true")
  end

  resource(:deployment_azure_load_balancer_controller, battery, state) do
    namespace = base_namespace(state)
    cluster_name = Core.cluster_name(state)

    template =
      %{}
      |> B.spec(%{
        "serviceAccountName" => @app_name,
        "nodeSelector" => %{"kubernetes.io/os" => "linux"},
        "containers" => [
          %{
            "name" => @app_name,
            "image" => battery.config.image,
            "args" => [
              "--cluster-name=#{cluster_name}",
              "--resource-group=#{battery.config.resource_group_name}",
              "--subscription-id=#{battery.config.subscription_id}",
              "--tenant-id=#{battery.config.tenant_id}",
              "--node-resource-group=#{battery.config.node_resource_group}",
              "--location=#{battery.config.location}",
              "--vnet-name=#{battery.config.vnet_name}",
              "--subnet-name=#{battery.config.subnet_name}",
              "--v=2"
            ],
            "env" => [
              %{
                "name" => "AZURE_CLIENT_ID",
                "value" => battery.config.kubelet_identity_id
              },
              %{
                "name" => "AZURE_TENANT_ID",
                "value" => battery.config.tenant_id
              },
              %{
                "name" => "AZURE_SUBSCRIPTION_ID",
                "value" => battery.config.subscription_id
              }
            ],
            "resources" => %{
              "limits" => %{"cpu" => "200m", "memory" => "500Mi"},
              "requests" => %{"cpu" => "100m", "memory" => "200Mi"}
            },
            "securityContext" => %{
              "allowPrivilegeEscalation" => false,
              "readOnlyRootFilesystem" => true,
              "runAsNonRoot" => true,
              "runAsUser" => 65534
            }
          }
        ]
      })

    :deployment
    |> B.build_resource()
    |> B.name(@app_name)
    |> B.namespace(namespace)
    |> B.label("battery/app", @app_name)
    |> B.spec(%{
      "replicas" => 1,
      "selector" => %{"matchLabels" => %{"app" => @app_name}},
      "template" => template |> B.label("app", @app_name)
    })
  end

  resource(:service_azure_load_balancer_webhook_service, _battery, state) do
    namespace = base_namespace(state)

    :service
    |> B.build_resource()
    |> B.name("azure-load-balancer-webhook-service")
    |> B.namespace(namespace)
    |> B.spec(%{
      "ports" => [%{"name" => "webhook-server", "port" => 443, "targetPort" => 9443}],
      "selector" => %{"app" => @app_name}
    })
  end

  resource(:ingress_class_azure, _battery, _state) do
    :ingress_class
    |> B.build_resource()
    |> B.name("azure")
    |> B.spec(%{
      "controller" => "ingress.azure.io/alb"
    })
    |> B.annotation("ingressclass.kubernetes.io/is-default-class", "false")
  end
end

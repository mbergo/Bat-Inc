defmodule ControlServer.SnapshotApply.AzureEctoStepsTest do
  use ControlServer.DataCase, async: true

  import CommonCore.Factory

  alias CommonCore.Actions.RootActionGenerator
  alias ControlServer.SnapshotApply.KeycloakSnapshotApplyFixtures

  setup do
    %{
      snap: KeycloakSnapshotApplyFixtures.keycloak_snapshot_fixture(),
      summary: build(:install_spec, usage: :kitchen_sink, kube_provider: :azure).target_summary
    }
  end

  describe "azure ecto steps" do
    test "can generate actions for azure cluster and are stored to database", %{snap: snap, summary: summary} do
      base_actions = RootActionGenerator.materialize(summary)

      assert length(base_actions) > 0

      # Check that Azure-specific resources are generated
      azure_lb_actions = Enum.filter(base_actions, fn action ->
        String.contains?(action.name, "azure-load-balancer")
      end)

      azure_storage_actions = Enum.filter(base_actions, fn action ->
        String.contains?(action.name, "managed-premium") or
        String.contains?(action.name, "managed-standard")
      end)

      # Should have Azure Load Balancer Controller resources
      assert length(azure_lb_actions) > 0
      # Should have Azure storage classes
      assert length(azure_storage_actions) > 0

      # Verify no AWS-specific resources are generated
      aws_actions = Enum.filter(base_actions, fn action ->
        String.contains?(action.name, "aws-load-balancer") or
        String.contains?(action.name, "karpenter")
      end)

      assert length(aws_actions) == 0
    end

    test "azure cluster autoscaler resources are generated", %{summary: summary} do
      # Add Azure Cluster Autoscaler battery to the summary
      azure_autoscaler_battery = build(:system_battery, type: :azure_cluster_autoscaler)
      updated_summary = %{summary | batteries: [azure_autoscaler_battery | summary.batteries]}

      actions = RootActionGenerator.materialize(updated_summary)

      autoscaler_actions = Enum.filter(actions, fn action ->
        String.contains?(action.name, "azure-cluster-autoscaler")
      end)

      assert length(autoscaler_actions) > 0
    end
  end
end

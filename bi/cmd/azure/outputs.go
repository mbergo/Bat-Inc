/*
Copyright © 2024 Batteries Included
*/
package azure

import (
	"encoding/json"
	"fmt"
	"log"
	"os"

	"github.com/spf13/cobra"
)

type AzureOutputs struct {
	ResourceGroupName    string `json:"resource_group_name"`
	ClusterName         string `json:"cluster_name"`
	Location            string `json:"location"`
	NodeResourceGroup   string `json:"node_resource_group"`
	KubeletIdentityID   string `json:"kubelet_identity_id"`
	TenantID            string `json:"tenant_id"`
	SubscriptionID      string `json:"subscription_id"`
	VnetName            string `json:"vnet_name"`
	SubnetName          string `json:"subnet_name"`
}

var outputsCmd = &cobra.Command{
	Use:   "outputs",
	Short: "Get Azure AKS cluster outputs",
	Long: `Get Azure AKS cluster outputs including resource group, 
cluster name, location, and other important configuration values 
needed for Batteries Included installation.`,
	Run: func(cmd *cobra.Command, args []string) {
		getAzureOutputs()
	},
}

func getAzureOutputs() {
	// Read outputs from environment variables or Azure CLI
	outputs := AzureOutputs{
		ResourceGroupName:  getEnvOrDefault("AZURE_RESOURCE_GROUP", ""),
		ClusterName:       getEnvOrDefault("AZURE_CLUSTER_NAME", ""),
		Location:          getEnvOrDefault("AZURE_LOCATION", ""),
		NodeResourceGroup: getEnvOrDefault("AZURE_NODE_RESOURCE_GROUP", ""),
		KubeletIdentityID: getEnvOrDefault("AZURE_KUBELET_IDENTITY_ID", ""),
		TenantID:          getEnvOrDefault("AZURE_TENANT_ID", ""),
		SubscriptionID:    getEnvOrDefault("AZURE_SUBSCRIPTION_ID", ""),
		VnetName:          getEnvOrDefault("AZURE_VNET_NAME", ""),
		SubnetName:        getEnvOrDefault("AZURE_SUBNET_NAME", ""),
	}

	jsonOutput, err := json.MarshalIndent(outputs, "", "  ")
	if err != nil {
		log.Fatalf("Failed to marshal outputs to JSON: %v", err)
	}

	fmt.Println(string(jsonOutput))
}

func getEnvOrDefault(key, defaultValue string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return defaultValue
}

func init() {
	azureCmd.AddCommand(outputsCmd)
}

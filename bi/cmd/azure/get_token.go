/*
Copyright © 2024 Batteries Included
*/
package azure

import (
	"context"
	"fmt"
	"log"
	"os"

	"github.com/Azure/azure-sdk-for-go/sdk/azidentity"
	"github.com/spf13/cobra"
)

var getTokenCmd = &cobra.Command{
	Use:   "get-token",
	Short: "Get Azure authentication token for AKS cluster access",
	Long: `Get Azure authentication token that can be used to authenticate 
with Azure Kubernetes Service (AKS) clusters. This token is used by 
kubectl to authenticate with the AKS API server.`,
	Run: func(cmd *cobra.Command, args []string) {
		getAzureToken()
	},
}

func getAzureToken() {
	// Create a default Azure credential chain
	cred, err := azidentity.NewDefaultAzureCredential(nil)
	if err != nil {
		log.Fatalf("Failed to create Azure credential: %v", err)
	}

	// Get token for AKS
	ctx := context.Background()
	token, err := cred.GetToken(ctx, azidentity.TokenRequestOptions{
		Scopes: []string{"6dae42f8-4368-4678-94ff-3960e28e3630/.default"}, // AKS scope
	})
	if err != nil {
		log.Fatalf("Failed to get Azure token: %v", err)
	}

	fmt.Printf(`{
  "apiVersion": "client.authentication.k8s.io/v1beta1",
  "kind": "ExecCredential",
  "status": {
    "token": "%s"
  }
}`, token.Token)
}

func init() {
	azureCmd.AddCommand(getTokenCmd)
}

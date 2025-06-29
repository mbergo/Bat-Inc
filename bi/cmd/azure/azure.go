/*
Copyright © 2024 Batteries Included
*/
package azure

import (
	"bi/cmd"

	"github.com/spf13/cobra"
)

var azureCmd = &cobra.Command{
	Use:   "azure",
	Short: "Commands for working with Azure Kubernetes clusters",
	Long: `Azure AKS is a managed Kubernetes service 
that makes it easy for you to run Kubernetes on Azure
without needing to install, operate, and maintain 
your own Kubernetes control plane or nodes.`,
}

func init() {
	cmd.RootCmd.AddCommand(azureCmd)
}

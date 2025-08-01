package main

import (
	"fmt"
	"log"
	"os"

	"breakpad-server/internal/api"
	"breakpad-server/internal/database"
	"breakpad-server/internal/processor"

	"github.com/gin-gonic/gin"
	"github.com/spf13/cobra"
	"github.com/spf13/viper"
)

var (
	version = "1.0.0"
	cfgFile string
)

func main() {
	var rootCmd = &cobra.Command{
		Use:   "breakpad-server",
		Short: "Breakpad Crash Reporting Server",
		Long: `A lightweight, single-binary Breakpad crash reporting server
with embedded SQLite database and web dashboard.`,
		Version: version,
		Run:     runServer,
	}

	rootCmd.PersistentFlags().StringVar(&cfgFile, "config", "", "config file (default is ./config.yaml)")
	rootCmd.Flags().StringP("port", "p", "8080", "Server port")
	rootCmd.Flags().StringP("host", "H", "0.0.0.0", "Server host")
	rootCmd.Flags().StringP("database", "d", "./breakpad.db", "SQLite database file path")
	rootCmd.Flags().StringP("storage", "s", "./data", "Storage directory for crash dumps")
	rootCmd.Flags().BoolP("debug", "D", false, "Enable debug mode")

	// Bind flags to viper
	viper.BindPFlag("port", rootCmd.Flags().Lookup("port"))
	viper.BindPFlag("host", rootCmd.Flags().Lookup("host"))
	viper.BindPFlag("database", rootCmd.Flags().Lookup("database"))
	viper.BindPFlag("storage", rootCmd.Flags().Lookup("storage"))
	viper.BindPFlag("debug", rootCmd.Flags().Lookup("debug"))

	if err := rootCmd.Execute(); err != nil {
		fmt.Println(err)
		os.Exit(1)
	}
}

func runServer(cmd *cobra.Command, args []string) {
	// Initialize configuration
	initConfig()

	// Set Gin mode
	if !viper.GetBool("debug") {
		gin.SetMode(gin.ReleaseMode)
	}

	// Initialize database
	db, err := database.Initialize(viper.GetString("database"))
	if err != nil {
		log.Fatalf("Failed to initialize database: %v", err)
	}

	// Initialize crash processor
	proc := processor.New(viper.GetString("storage"))

	// Initialize API server
	server := api.NewServer(db, proc)

	// Start server
	addr := fmt.Sprintf("%s:%s", viper.GetString("host"), viper.GetString("port"))
	log.Printf("🚀 Breakpad Server v%s starting on %s", version, addr)
	log.Printf("📁 Storage directory: %s", viper.GetString("storage"))
	log.Printf("🗄️  Database: %s", viper.GetString("database"))
	log.Printf("🌐 Dashboard: http://%s", addr)

	if err := server.Start(addr); err != nil {
		log.Fatalf("Failed to start server: %v", err)
	}
}

func initConfig() {
	if cfgFile != "" {
		viper.SetConfigFile(cfgFile)
	} else {
		viper.SetConfigName("config")
		viper.SetConfigType("yaml")
		viper.AddConfigPath(".")
		viper.AddConfigPath("./config")
	}

	viper.AutomaticEnv()

	if err := viper.ReadInConfig(); err == nil {
		log.Printf("Using config file: %s", viper.ConfigFileUsed())
	}
}
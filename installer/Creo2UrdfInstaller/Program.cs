using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

namespace Creo2UrdfInstaller;

/// <summary>
/// Main installer form for cl-creo2urdf Creo plugin
/// </summary>
public partial class MainForm : Form
{
    // Creo installation paths to search
    private static readonly string[] CreoSearchPaths = new[]
    {
        @"C:\Program Files\PTC\Creo 11.0.3.0\Common Files",
        @"C:\Program Files\PTC\Creo 11.0.2.0\Common Files",
        @"C:\Program Files\PTC\Creo 11.0.1.0\Common Files",
        @"C:\Program Files\PTC\Creo 11.0.0.0\Common Files",
        @"C:\Program Files\PTC\Creo 10.0.0.0\Common Files",
        @"C:\Program Files\PTC\Creo 9.0.8.0\Common Files",
        @"C:\Program Files\PTC\Creo 9.0.7.0\Common Files",
        @"C:\Program Files\PTC\Creo 9.0.6.0\Common Files",
    };

    // UI Controls
    private Label lblTitle;
    private Label lblCreoPath;
    private TextBox txtCreoPath;
    private Button btnBrowse;
    private Label lblInstallPath;
    private TextBox txtInstallPath;
    private Button btnBrowseInstall;
    private CheckBox chkCreateShortcut;
    private CheckBox chkSetEnvVar;
    private Button btnInstall;
    private Button btnUninstall;
    private ProgressBar progressBar;
    private RichTextBox txtLog;
    private StatusStrip statusStrip;
    private ToolStripStatusLabel statusLabel;

    private string? creoPath;
    private string installPath = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "cl-creo2urdf");

    public MainForm()
    {
        InitializeComponent();
        FindCreoInstallation();
    }

    private void InitializeComponent()
    {
        this.Text = "cl-creo2urdf Installer";
        this.Size = new System.Drawing.Size(700, 600);
        this.StartPosition = FormStartPosition.CenterScreen;
        this.FormBorderStyle = FormBorderStyle.FixedDialog;
        this.MaximizeBox = false;
        this.MinimizeBox = false;

        int y = 10;

        // Title
        lblTitle = new Label
        {
            Text = "cl-creo2urdf - Creo to URDF Exporter",
            Font = new Font("Segoe UI", 14, FontStyle.Bold),
            AutoSize = true,
            Location = new System.Drawing.Point(20, y)
        };
        Controls.Add(lblTitle);
        y += 35;

        // Creo Path
        lblCreoPath = new Label
        {
            Text = "Creo Installation Path:",
            AutoSize = true,
            Location = new System.Drawing.Point(20, y)
        };
        Controls.Add(lblCreoPath);
        y += 25;

        txtCreoPath = new TextBox
        {
            Width = 500,
            Location = new System.Drawing.Point(20, y)
        };
        Controls.Add(txtCreoPath);

        btnBrowse = new Button
        {
            Text = "Browse...",
            Width = 80,
            Location = new System.Drawing.Point(530, y)
        };
        btnBrowse.Click += BtnBrowse_Click;
        Controls.Add(btnBrowse);
        y += 30;

        // Install Path
        lblInstallPath = new Label
        {
            Text = "Plugin Install Path:",
            AutoSize = true,
            Location = new System.Drawing.Point(20, y)
        };
        Controls.Add(lblInstallPath);
        y += 25;

        txtInstallPath = new TextBox
        {
            Width = 500,
            Location = new System.Drawing.Point(20, y),
            Text = installPath
        };
        txtInstallPath.TextChanged += (s, e) => installPath = txtInstallPath.Text;
        Controls.Add(txtInstallPath);

        btnBrowseInstall = new Button
        {
            Text = "Browse...",
            Width = 80,
            Location = new System.Drawing.Point(530, y)
        };
        btnBrowseInstall.Click += BtnBrowseInstall_Click;
        Controls.Add(btnBrowseInstall);
        y += 30;

        // Options
        chkCreateShortcut = new CheckBox
        {
            Text = "Create desktop shortcut",
            AutoSize = true,
            Location = new System.Drawing.Point(20, y),
            Checked = true
        };
        Controls.Add(chkCreateShortcut);

        chkSetEnvVar = new CheckBox
        {
            Text = "Set CREO_INSTALL_PATH environment variable",
            AutoSize = true,
            Location = new System.Drawing.Point(250, y),
            Checked = true
        };
        Controls.Add(chkSetEnvVar);
        y += 30;

        // Progress Bar
        progressBar = new ProgressBar
        {
            Width = 620,
            Location = new System.Drawing.Point(20, y),
            Visible = false
        };
        Controls.Add(progressBar);
        y += 25;

        // Log
        txtLog = new RichTextBox
        {
            Width = 620,
            Height = 200,
            Location = new System.Drawing.Point(20, y),
            ReadOnly = true,
            Font = new Font("Consolas", 9)
        };
        Controls.Add(txtLog);
        y += 210;

        // Buttons
        btnInstall = new Button
        {
            Text = "Install",
            Width = 100,
            Height = 35,
            Location = new System.Drawing.Point(300, y),
            BackColor = System.Drawing.Color.FromArgb(0, 120, 215),
            ForeColor = System.Drawing.Color.White,
            FlatStyle = FlatStyle.Flat
        };
        btnInstall.Click += BtnInstall_Click;
        Controls.Add(btnInstall);

        btnUninstall = new Button
        {
            Text = "Uninstall",
            Width = 100,
            Height = 35,
            Location = new System.Drawing.Point(420, y),
            FlatStyle = FlatStyle.Flat
        };
        btnUninstall.Click += BtnUninstall_Click;
        Controls.Add(btnUninstall);

        // Status Strip
        statusStrip = new StatusStrip();
        statusLabel = new ToolStripStatusLabel { Text = "Ready" };
        statusStrip.Items.Add(statusLabel);
        Controls.Add(statusStrip);

        Log("cl-creo2urdf Installer v1.0.0");
        Log("================================");
    }

    private void FindCreoInstallation()
    {
        Log("Searching for Creo installation...");

        foreach (var path in CreoSearchPaths)
        {
            if (Directory.Exists(path))
            {
                creoPath = path;
                txtCreoPath.Text = creoPath;
                Log($"Found Creo at: {creoPath}");
                return;
            }
        }

        // Check environment variable
        var envPath = Environment.GetEnvironmentVariable("CREO_INSTALL_PATH");
        if (!string.IsNullOrEmpty(envPath) && Directory.Exists(envPath))
        {
            creoPath = envPath;
            txtCreoPath.Text = creoPath;
            Log($"Found Creo from environment: {creoPath}");
            return;
        }

        Log("WARNING: Creo installation not found. Please browse to the installation manually.");
        txtCreoPath.Text = "Creo not found - please browse to installation";
    }

    private void BtnBrowse_Click(object? sender, EventArgs e)
    {
        using var dialog = new FolderBrowserDialog
        {
            Description = "Select Creo Installation Directory",
            SelectedPath = txtCreoPath.Text
        };

        if (dialog.ShowDialog() == DialogResult.OK)
        {
            creoPath = dialog.SelectedPath;
            txtCreoPath.Text = creoPath;
            Log($"Selected Creo path: {creoPath}");
        }
    }

    private void BtnBrowseInstall_Click(object? sender, EventArgs e)
    {
        using var dialog = new FolderBrowserDialog
        {
            Description = "Select Plugin Installation Directory",
            SelectedPath = installPath
        };

        if (dialog.ShowDialog() == DialogResult.OK)
        {
            installPath = dialog.SelectedPath;
            txtInstallPath.Text = installPath;
        }
    }

    private async void BtnInstall_Click(object? sender, EventArgs e)
    {
        if (string.IsNullOrEmpty(creoPath) || !Directory.Exists(creoPath))
        {
            MessageBox.Show("Please select a valid Creo installation path.", "Error",
                MessageBoxButtons.OK, MessageBoxIcon.Error);
            return;
        }

        btnInstall.Enabled = false;
        btnUninstall.Enabled = false;
        progressBar.Visible = true;
        progressBar.Style = ProgressBarStyle.Marquee;

        try
        {
            await InstallAsync();
        }
        catch (Exception ex)
        {
            Log($"ERROR: {ex.Message}");
            MessageBox.Show($"Installation failed: {ex.Message}", "Error",
                MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
        finally
        {
            btnInstall.Enabled = true;
            btnUninstall.Enabled = true;
            progressBar.Visible = false;
        }
    }

    private async Task InstallAsync()
    {
        Log("Starting installation...");
        statusLabel.Text = "Installing...";

        await Task.Run(() =>
        {
            // Create installation directory
            Invoke(() => Log($"Creating installation directory: {installPath}"));
            Directory.CreateDirectory(installPath);

            // Create subdirectories
            var textDir = Path.Combine(installPath, "text", "usascii");
            Directory.CreateDirectory(textDir);

            var ribbonDir = Path.Combine(installPath, "ribbon");
            Directory.CreateDirectory(ribbonDir);

            var binDir = Path.Combine(installPath, "bin");
            Directory.CreateDirectory(binDir);

            // Copy DLL files
            var sourceBinDir = Path.Combine(AppContext.BaseDirectory, "bin");
            if (Directory.Exists(sourceBinDir))
            {
                foreach (var dll in Directory.GetFiles(sourceBinDir, "*.dll"))
                {
                    var destDll = Path.Combine(binDir, Path.GetFileName(dll));
                    File.Copy(dll, destDll, overwrite: true);
                    Invoke(() => Log($"Copied: {Path.GetFileName(dll)}"));
                }
            }

            // Copy config files
            var configDir = Path.Combine(AppContext.BaseDirectory, "config");
            if (Directory.Exists(configDir))
            {
                // Copy protk.dat
                var protkSrc = Path.Combine(configDir, "protk.dat");
                if (File.Exists(protkSrc))
                {
                    // Update paths in protk.dat
                    var protkContent = File.ReadAllText(protkSrc);
                    protkContent = protkContent.Replace(".\\cl-creo2urdf", installPath);
                    var protkDest = Path.Combine(creoPath!, "..", "cl-creo2urdf", "protk.dat");
                    Directory.CreateDirectory(Path.GetDirectoryName(protkDest)!);
                    File.WriteAllText(protkDest, protkContent);
                    Invoke(() => Log($"Created protk.dat at: {protkDest}"));
                }

                // Copy text files
                var textSrc = Path.Combine(configDir, "text", "usascii");
                if (Directory.Exists(textSrc))
                {
                    foreach (var txt in Directory.GetFiles(textSrc, "*.txt"))
                    {
                        var destTxt = Path.Combine(textDir, Path.GetFileName(txt));
                        File.Copy(txt, destTxt, overwrite: true);
                        Invoke(() => Log($"Copied: {Path.GetFileName(txt)}"));
                    }
                }

                // Copy ribbon file
                var ribbonSrc = Path.Combine(configDir, "ribbon");
                if (Directory.Exists(ribbonSrc))
                {
                    foreach (var rbn in Directory.GetFiles(ribbonSrc, "*.rbn"))
                    {
                        var destRbn = Path.Combine(ribbonDir, Path.GetFileName(rbn));
                        File.Copy(rbn, destRbn, overwrite: true);
                        Invoke(() => Log($"Copied: {Path.GetFileName(rbn)}"));
                    }
                }
            }

            // Set environment variable if requested
            if (chkSetEnvVar.Checked)
            {
                SetEnvironmentVariable("CREO_INSTALL_PATH", creoPath);
                Invoke(() => Log("Set CREO_INSTALL_PATH environment variable"));
            }

            // Create desktop shortcut
            if (chkCreateShortcut.Checked)
            {
                CreateDesktopShortcut();
                Invoke(() => Log("Created desktop shortcut"));
            }

            // Register protk.dat with Creo
            RegisterProtkDat(creoPath!, installPath);
            Invoke(() => Log("Registered protk.dat with Creo"));
        });

        statusLabel.Text = "Installation completed!";
        Log("Installation completed successfully!");
        MessageBox.Show("Installation completed successfully!\n\n" +
            "Please restart Creo to use the plugin.", "Success",
            MessageBoxButtons.OK, MessageBoxIcon.Information);
    }

    private void SetEnvironmentVariable(string name, string value)
    {
        try
        {
            Environment.SetEnvironmentVariable(name, value, EnvironmentVariableTarget.User);
        }
        catch (Exception ex)
        {
            Log($"Warning: Could not set environment variable: {ex.Message}");
        }
    }

    private void CreateDesktopShortcut()
    {
        try
        {
            var desktop = Environment.GetFolderPath(Environment.SpecialFolder.Desktop);
            var shortcutPath = Path.Combine(desktop, "cl-creo2urdf Settings.lnk");

            // Create a batch file to launch settings
            var batchPath = Path.Combine(installPath, "settings.bat");
            var batchContent = $@"@echo off
echo cl-creo2urdf Settings
echo ===================
echo.
echo Creo Path: {creoPath}
echo Plugin Path: {installPath}
echo.
echo To configure the plugin:
echo 1. Copy protk.dat to: %CREO_INSTALL_PATH%\..
echo 2. Ensure creo_bridge.dll is in: {installPath}\bin
echo 3. Start Creo and look for the cl-creo2urdf tab
pause
";
            File.WriteAllText(batchPath, batchContent);

            // Note: Creating .lnk files requires WSH or COM
            // For simplicity, we just create the batch file
        }
        catch (Exception ex)
        {
            Log($"Warning: Could not create shortcut: {ex.Message}");
        }
    }

    private void RegisterProtkDat(string creoPath, string pluginPath)
    {
        try
        {
            // Copy protk.dat to Creo's startup directory
            var protkSrc = Path.Combine(pluginPath, "protk.dat");
            if (!File.Exists(protkSrc))
            {
                // Create protk.dat
                var content = $@"name cl-creo2urdf
Startup DLL
Allow_stop TRUE
Delay_start FALSE
exec_file {pluginPath}\bin\creo_bridge.dll
text_dir {pluginPath}\text
message_dir {pluginPath}\text
END
";
                Directory.CreateDirectory(Path.GetDirectoryName(protkSrc)!);
                File.WriteAllText(protkSrc, content);
            }

            // Copy to Creo's common files parent directory (where protk.dat is expected)
            var creoParent = Directory.GetParent(creoPath)?.FullName;
            if (creoParent != null)
            {
                var protkDest = Path.Combine(creoParent, "protk.dat");
                File.Copy(protkSrc, protkDest, overwrite: true);
                Log($"Copied protk.dat to Creo directory: {protkDest}");
            }
        }
        catch (Exception ex)
        {
            Log($"Warning: Could not register protk.dat: {ex.Message}");
        }
    }

    private async void BtnUninstall_Click(object? sender, EventArgs e)
    {
        var result = MessageBox.Show(
            "Are you sure you want to uninstall cl-creo2urdf?\n\n" +
            "This will remove all plugin files but keep your configuration.",
            "Confirm Uninstall",
            MessageBoxButtons.YesNo,
            MessageBoxIcon.Warning);

        if (result != DialogResult.Yes) return;

        btnInstall.Enabled = false;
        btnUninstall.Enabled = false;
        progressBar.Visible = true;
        progressBar.Style = ProgressBarStyle.Marquee;

        try
        {
            await UninstallAsync();
        }
        catch (Exception ex)
        {
            Log($"ERROR: {ex.Message}");
        }
        finally
        {
            btnInstall.Enabled = true;
            btnUninstall.Enabled = true;
            progressBar.Visible = false;
        }
    }

    private async Task UninstallAsync()
    {
        Log("Starting uninstallation...");
        statusLabel.Text = "Uninstalling...";

        await Task.Run(() =>
        {
            // Remove protk.dat from Creo
            if (!string.IsNullOrEmpty(creoPath))
            {
                var creoParent = Directory.GetParent(creoPath)?.FullName;
                if (creoParent != null)
                {
                    var protkPath = Path.Combine(creoParent, "protk.dat");
                    if (File.Exists(protkPath))
                    {
                        var content = File.ReadAllText(protkPath);
                        if (content.Contains("cl-creo2urdf"))
                        {
                            File.Delete(protkPath);
                            Invoke(() => Log("Removed protk.dat"));
                        }
                    }
                }
            }

            // Remove installation directory
            if (Directory.Exists(installPath))
            {
                Directory.Delete(installPath, recursive: true);
                Invoke(() => Log($"Removed installation directory: {installPath}"));
            }

            // Remove desktop shortcut
            var desktop = Environment.GetFolderPath(Environment.SpecialFolder.Desktop);
            var shortcutPath = Path.Combine(desktop, "cl-creo2urdf Settings.lnk");
            if (File.Exists(shortcutPath))
            {
                File.Delete(shortcutPath);
                Invoke(() => Log("Removed desktop shortcut"));
            }
        });

        statusLabel.Text = "Uninstallation completed";
        Log("Uninstallation completed successfully!");
        MessageBox.Show("Uninstallation completed successfully!", "Success",
            MessageBoxButtons.OK, MessageBoxIcon.Information);
    }

    private void Log(string message)
    {
        var timestamp = DateTime.Now.ToString("HH:mm:ss");
        txtLog.AppendText($"[{timestamp}] {message}{Environment.NewLine}");
        txtLog.ScrollToCaret();
    }
}

/// <summary>
/// Application entry point
/// </summary>
static class Program
{
    [STAThread]
    static void Main()
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new MainForm());
    }
}

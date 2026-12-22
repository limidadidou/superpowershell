Set-StrictMode -Version Latest

if (-not ('SuperPowerShell.Fx' -as [type])) {
    Add-Type -ReferencedAssemblies @(
        'System.Windows.Forms',
        'System.Drawing'
    ) -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

namespace SuperPowerShell
{
    public struct Particle
    {
        public float X;
        public float Y;
        public float Vx;
        public float Vy;
        public float Size;
        public float Life;
        public float MaxLife;
        public Color Color;
    }

    public sealed class FxCanvas : Control
    {
        private readonly List<Particle> _particles = new List<Particle>();
        private readonly Random _rng = new Random();
        private readonly Timer _timer;

        private Color _topColor = Color.FromArgb(20, 24, 48);
        private Color _bottomColor = Color.FromArgb(8, 10, 22);
        private string _titleText = "SuperPowerShell FX";
        private Color _textColor = Color.White;
        private int _shakeMagnitude = 8;

        public Color TopColor { get { return _topColor; } set { _topColor = value; } }
        public Color BottomColor { get { return _bottomColor; } set { _bottomColor = value; } }
        public string TitleText { get { return _titleText; } set { _titleText = value; } }
        public Color TextColor { get { return _textColor; } set { _textColor = value; } }
        public float PulsePhase { get; set; }
        public int ShakeRemaining { get; set; }
        public int ShakeMagnitude { get { return _shakeMagnitude; } set { _shakeMagnitude = value; } }

        public FxCanvas()
        {
            DoubleBuffered = true;
            SetStyle(
                ControlStyles.AllPaintingInWmPaint |
                ControlStyles.UserPaint |
                ControlStyles.OptimizedDoubleBuffer,
                true
            );

            _timer = new Timer();
            _timer.Interval = 16;
            _timer.Tick += StepFrameTick;
            _timer.Start();
        }

        private void StepFrameTick(object sender, EventArgs e)
        {
            StepFrame();
        }

        public void SpawnBurst(int count, float x, float y, Color baseColor)
        {
            for (int i = 0; i < count; i++)
            {
                double angle = _rng.NextDouble() * Math.PI * 2.0;
                double speed = 1.5 + _rng.NextDouble() * 6.5;
                float life = 25 + _rng.Next(35);

                Particle p = new Particle();
                p.X = x;
                p.Y = y;
                p.Vx = (float)(Math.Cos(angle) * speed);
                p.Vy = (float)(Math.Sin(angle) * speed) - 1.5f;
                p.Size = 3f + (float)(_rng.NextDouble() * 6.0);
                p.Life = life;
                p.MaxLife = life;
                p.Color = baseColor;
                _particles.Add(p);
            }
        }

        public void TriggerShake(int frames, int magnitude)
        {
            ShakeRemaining = Math.Max(ShakeRemaining, frames);
            ShakeMagnitude = magnitude;
        }

        private void StepFrame()
        {
            PulsePhase += 0.06f;

            for (int i = _particles.Count - 1; i >= 0; i--)
            {
                Particle p = _particles[i];
                p.X += p.Vx;
                p.Y += p.Vy;
                p.Vy += 0.14f;
                p.Life -= 1f;

                if (p.Life <= 0f)
                {
                    _particles.RemoveAt(i);
                }
                else
                {
                    _particles[i] = p;
                }
            }

            if (ShakeRemaining > 0)
            {
                ShakeRemaining--;
            }

            Invalidate();
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;

            int ox = 0;
            int oy = 0;
            if (ShakeRemaining > 0)
            {
                ox = _rng.Next(-ShakeMagnitude, ShakeMagnitude + 1);
                oy = _rng.Next(-ShakeMagnitude, ShakeMagnitude + 1);
            }

            Rectangle rect = new Rectangle(0, 0, Math.Max(1, Width), Math.Max(1, Height));
            using (LinearGradientBrush grad = new LinearGradientBrush(rect, TopColor, BottomColor, LinearGradientMode.Vertical))
            {
                g.FillRectangle(grad, rect);
            }

            float pulse = (float)(0.5 + 0.5 * Math.Sin(PulsePhase));
            float radius = 55f + pulse * 35f;
            float cx = Width * 0.5f + ox;
            float cy = Height * 0.5f + oy;

            int haloAlpha = (int)(35 + pulse * 70);
            using (SolidBrush brush = new SolidBrush(Color.FromArgb(haloAlpha, 0, 210, 255)))
            {
                g.FillEllipse(brush, cx - radius, cy - radius, radius * 2f, radius * 2f);
            }

            foreach (Particle p in _particles)
            {
                float ratio = Math.Max(0f, p.Life / p.MaxLife);
                int alpha = (int)(ratio * 255f);
                using (SolidBrush b = new SolidBrush(Color.FromArgb(alpha, p.Color)))
                {
                    g.FillEllipse(b, p.X + ox - p.Size * 0.5f, p.Y + oy - p.Size * 0.5f, p.Size, p.Size);
                }
            }

            if (!string.IsNullOrEmpty(TitleText))
            {
                using (Font font = new Font("Segoe UI", 18f, FontStyle.Bold))
                using (SolidBrush brush = new SolidBrush(TextColor))
                {
                    StringFormat sf = new StringFormat();
                    sf.Alignment = StringAlignment.Center;
                    sf.LineAlignment = StringAlignment.Center;
                    g.DrawString(TitleText, font, brush, new RectangleF(ox, oy, Width, Height), sf);
                }
            }
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                _timer.Stop();
                _timer.Dispose();
            }
            base.Dispose(disposing);
        }
    }

    public static class Fx
    {
        public static void FadeForm(Form form, double targetOpacity, int stepMs, double step)
        {
            if (form == null) throw new ArgumentNullException("form");
            targetOpacity = Math.Max(0.0, Math.Min(1.0, targetOpacity));

            Timer t = new Timer();
            t.Interval = stepMs;
            t.Tick += delegate(object s, EventArgs e)
            {
                if (Math.Abs(form.Opacity - targetOpacity) <= step)
                {
                    form.Opacity = targetOpacity;
                    t.Stop();
                    t.Dispose();
                    return;
                }
                form.Opacity += (form.Opacity < targetOpacity) ? step : -step;
            };
            t.Start();
        }
    }
}
"@
}

function New-FxWindow {
    [CmdletBinding()]
    param(
        [string]$Title = "SuperPowerShell",
        [int]$Width = 640,
        [int]$Height = 380,
        [string]$Text = "Clica ou usa Invoke-FxBurst",
        [string]$TopHex = "#141830",
        [string]$BottomHex = "#080A16"
    )

    [System.Windows.Forms.Application]::EnableVisualStyles()

    $form = New-Object System.Windows.Forms.Form
    $form.Text = $Title
    $form.ClientSize = New-Object System.Drawing.Size($Width, $Height)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.Opacity = 0.0

    $canvas = New-Object SuperPowerShell.FxCanvas
    $canvas.Dock = [System.Windows.Forms.DockStyle]::Fill
    $canvas.TopColor = [System.Drawing.ColorTranslator]::FromHtml($TopHex)
    $canvas.BottomColor = [System.Drawing.ColorTranslator]::FromHtml($BottomHex)
    $canvas.TitleText = $Text

    $canvas.Add_MouseDown({
        param($sender, $e)
        $sender.SpawnBurst(28, [float]$e.X, [float]$e.Y, [System.Drawing.Color]::Cyan)
        $sender.TriggerShake(10, 6)
    })

    $form.Controls.Add($canvas)
    $form.Add_Shown({
        param($sender, $e)
        [SuperPowerShell.Fx]::FadeForm($sender, 1.0, 20, 0.08)
        $c = $sender.Controls[0]
        $c.SpawnBurst(40, [float]($c.Width / 2.0), [float]($c.Height / 2.0), [System.Drawing.Color]::Gold)
    })

    $form | Add-Member -NotePropertyName Canvas -NotePropertyValue $canvas -PassThru
}

function Invoke-FxBurst {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [SuperPowerShell.FxCanvas]$Canvas,
        [int]$Count = 35,
        [float]$X = -1,
        [float]$Y = -1,
        [string]$ColorHex = "#00E5FF"
    )

    if ($X -lt 0) { $X = [float]($Canvas.Width / 2.0) }
    if ($Y -lt 0) { $Y = [float]($Canvas.Height / 2.0) }

    $color = [System.Drawing.ColorTranslator]::FromHtml($ColorHex)
    $Canvas.SpawnBurst($Count, $X, $Y, $color)
}

function Invoke-FxShake {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [SuperPowerShell.FxCanvas]$Canvas,
        [int]$Frames = 14,
        [int]$Magnitude = 8
    )

    $Canvas.TriggerShake($Frames, $Magnitude)
}

function Set-FxFade {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [System.Windows.Forms.Form]$Window,
        [double]$TargetOpacity = 0.85,
        [int]$StepMs = 20,
        [double]$Step = 0.08
    )

    [SuperPowerShell.Fx]::FadeForm($Window, $TargetOpacity, $StepMs, $Step)
}
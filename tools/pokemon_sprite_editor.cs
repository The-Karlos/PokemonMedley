using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Windows.Forms;

namespace PokemonSpriteEditor
{
    public sealed class Command
    {
        public string Kind;
        public int Value;
        public int Duration;
    }

    public static class Animation
    {
        public static List<Command> Parse(string text, int frameCount)
        {
            var commands = new List<Command>();
            string[] lines = text.Replace("\r\n", "\n").Split('\n');
            for (int i = 0; i < lines.Length; i++)
            {
                string line = lines[i].Split(';')[0].Trim();
                if (line.Length == 0) continue;
                var match = Regex.Match(line, @"^(frame\s+(\d+)\s*,\s*(\d+)|setrepeat\s+(\d+)|dorepeat\s+(\d+)|endanim)$", RegexOptions.IgnoreCase);
                if (!match.Success) throw new InvalidDataException("Line " + (i + 1) + ": unsupported animation command.");
                var cmd = new Command();
                string kind = line.Split(' ', '\t')[0].ToLowerInvariant();
                cmd.Kind = kind;
                try
                {
                    if (kind == "frame")
                    {
                        cmd.Value = int.Parse(match.Groups[2].Value, CultureInfo.InvariantCulture);
                        cmd.Duration = int.Parse(match.Groups[3].Value, CultureInfo.InvariantCulture);
                        if (cmd.Value >= frameCount || cmd.Value > 252 || cmd.Duration > 255)
                            throw new InvalidDataException("Frame must exist and be at most 252; duration must be 0–255.");
                    }
                    else if (kind == "setrepeat" || kind == "dorepeat")
                    {
                        cmd.Value = int.Parse(match.Groups[kind == "setrepeat" ? 4 : 5].Value, CultureInfo.InvariantCulture);
                        if (cmd.Value > 255) throw new InvalidDataException("Repeat parameter must be 0–255.");
                    }
                }
                catch (OverflowException) { throw new InvalidDataException("Line " + (i + 1) + ": number is too large."); }
                if (commands.Count > 255) throw new InvalidDataException("An animation cannot exceed 256 commands.");
                if (commands.Any(c => c.Kind == "endanim")) throw new InvalidDataException("Line " + (i + 1) + ": commands after endanim cannot run.");
                commands.Add(cmd);
            }
            if (commands.Count == 0 || commands[commands.Count - 1].Kind != "endanim")
                throw new InvalidDataException("Animation must end with endanim.");
            for (int i = 0; i < commands.Count; i++)
                if (commands[i].Kind == "dorepeat" && commands[i].Value >= commands.Count)
                    throw new InvalidDataException("Command " + i + ": dorepeat points outside the script.");
            return commands;
        }

        public static void ValidatePlayback(List<Command> commands)
        {
            var player = new Player(commands);
            var states = new HashSet<int>();
            while (!player.Finished)
            {
                if (!states.Add(player.StateKey))
                    throw new InvalidDataException("Animation does not terminate; check repeat commands.");
                player.SkipWait();
                player.Advance();
            }
        }
    }

    public sealed class Player
    {
        readonly List<Command> commands;
        int index, repeat;
        public int Frame { get; private set; }
        public int Ticks { get; private set; }
        public bool Finished { get; private set; }
        public int StateKey { get { return index * 256 + repeat; } }

        public Player(List<Command> commands) { this.commands = commands; }

        public void SkipWait() { if (Ticks > 0) Ticks = 1; }

        public void Advance()
        {
            if (Finished) return;
            if (Ticks > 1) { Ticks--; return; }
            Ticks = 0;
            for (int steps = 0; steps < 1024; steps++)
            {
                if (index >= commands.Count) throw new InvalidDataException("Animation ran past its end.");
                Command cmd = commands[index++];
                if (cmd.Kind == "endanim") { Frame = 0; Finished = true; return; }
                if (cmd.Kind == "frame")
                {
                    Frame = cmd.Value;
                    Ticks = cmd.Duration == 0 ? 256 : cmd.Duration;
                    return;
                }
                if (cmd.Kind == "setrepeat") repeat = cmd.Value;
                else if (repeat == 0 || --repeat == 0) return;
                else index = cmd.Value;
            }
            throw new InvalidDataException("Animation loops without displaying a frame.");
        }
    }

    public sealed class Sprite
    {
        public int Size;
        public bool HadTransparency;
        public readonly List<Color[,]> Frames = new List<Color[,]>();
        public readonly List<Color> Colors = new List<Color>();
        string directory;

        public static Sprite Load(string path)
        {
            var sprite = new Sprite();
            sprite.directory = Path.GetDirectoryName(Path.GetFullPath(path));
            using (var image = new Bitmap(path))
            {
                int size = image.Width;
                if ((size != 40 && size != 48 && size != 56) || image.Height == 0 || image.Height % size != 0)
                    throw new InvalidDataException("Front PNG must be 40, 48, or 56 pixels wide and contain vertically stacked square frames.");
                if (image.Height / size > 253) throw new InvalidDataException("Sprite has more than 253 frames.");
                sprite.Size = size;
                for (int f = 0; f < image.Height / size; f++)
                {
                    var pixels = new Color[size, size];
                    for (int y = 0; y < size; y++)
                        for (int x = 0; x < size; x++)
                        {
                            Color c = image.GetPixel(x, f * size + y);
                            if (c.A != 0 && c.A != 255) throw new InvalidDataException("Partially transparent pixels are not supported.");
                            if (c.A == 0) { sprite.HadTransparency = true; c = Color.White; }
                            pixels[x, y] = c;
                            sprite.AddPaletteColor(c);
                        }
                    sprite.Frames.Add(pixels);
                }
            }
            string backPath = Path.Combine(Path.GetDirectoryName(path), "back.png");
            if (File.Exists(backPath))
            {
                using (var back = new Bitmap(backPath))
                    for (int y = 0; y < back.Height; y++)
                        for (int x = 0; x < back.Width; x++)
                            sprite.AddPaletteColor(back.GetPixel(x, y));
            }
            sprite.AddPaletteColor(Color.White);
            sprite.AddPaletteColor(Color.Black);
            sprite.Colors.Sort((a, b) => Luminance(b).CompareTo(Luminance(a)));
            return sprite;
        }

        void AddPaletteColor(Color color)
        {
            if (color.A != 0 && color.A != 255) throw new InvalidDataException("Partially transparent pixels are not supported.");
            if (color.A == 0) color = Color.White;
            if (!Colors.Any(old => (old.R >> 3) == (color.R >> 3) && (old.G >> 3) == (color.G >> 3) && (old.B >> 3) == (color.B >> 3)))
                Colors.Add(color);
        }

        static double Luminance(Color c) { return .299 * c.R + .587 * c.G + .114 * c.B; }

        static int ColorKey(Color c)
        {
            return ((c.R >> 3) << 10) | ((c.G >> 3) << 5) | (c.B >> 3);
        }

        static void AddImageColors(HashSet<int> colors, string path)
        {
            if (!File.Exists(path)) return;
            using (var image = new Bitmap(path))
                for (int y = 0; y < image.Height; y++)
                    for (int x = 0; x < image.Width; x++)
                    {
                        Color c = image.GetPixel(x, y);
                        if (c.A != 255) throw new InvalidDataException("Transparent pixels in " + path + " must be made opaque before building.");
                        colors.Add(ColorKey(c));
                    }
        }

        public void ValidatePalette()
        {
            var colors = new HashSet<int> { ColorKey(Color.White), ColorKey(Color.Black) };
            foreach (Color[,] frame in Frames)
                foreach (Color c in frame) colors.Add(ColorKey(c));
            AddImageColors(colors, Path.Combine(directory, "back.png"));
            string name = Path.GetFileName(directory);
            if (name.StartsWith("unown_", StringComparison.OrdinalIgnoreCase))
                foreach (string dir in Directory.GetDirectories(Path.GetDirectoryName(directory), "unown_*"))
                {
                    if (!String.Equals(dir, directory, StringComparison.OrdinalIgnoreCase))
                        AddImageColors(colors, Path.Combine(dir, "front.png"));
                    AddImageColors(colors, Path.Combine(dir, "back.png"));
                }
            if (colors.Count > 4)
                throw new InvalidDataException("The front and shared back sprites use " + colors.Count + " game colors including white and black. The build permits at most four; repaint the front or correct the other sprites' palettes.");
        }

        public void CloneFrame(int index)
        {
            if (Frames.Count >= 253) throw new InvalidDataException("A sprite cannot have more than 253 frames.");
            Frames.Add((Color[,])Frames[index].Clone());
        }

        public int TileCount()
        {
            var seen = new HashSet<string>();
            int width = Size / 8;
            int count = width * width;
            for (int f = 0; f < Frames.Count; f++)
                for (int x = 0; x < width; x++)
                    for (int y = 0; y < width; y++)
                    {
                        var key = new StringBuilder();
                        for (int py = 0; py < 8; py++)
                            for (int px = 0; px < 8; px++)
                            {
                                Color c = Frames[f][x * 8 + px, y * 8 + py];
                                key.Append((char)(((c.R >> 3) << 10) | ((c.G >> 3) << 5) | (c.B >> 3)));
                            }
                        string tile = key.ToString();
                        if (f == 0) seen.Add(tile);
                        else if (seen.Add(tile)) count++;
                    }
            return count;
        }

        public void Save(string path)
        {
            using (var image = new Bitmap(Size, Size * Frames.Count, PixelFormat.Format32bppArgb))
            {
                for (int f = 0; f < Frames.Count; f++)
                    for (int y = 0; y < Size; y++)
                        for (int x = 0; x < Size; x++)
                            image.SetPixel(x, f * Size + y, Frames[f][x, y]);
                image.Save(path, ImageFormat.Png);
            }
        }
    }

    public sealed class PixelCanvas : Control
    {
        public Sprite Sprite;
        public int Frame;
        public Color Ink;
        public bool Editable;
        public event EventHandler PixelsChanged;
        public event EventHandler StrokeStarted;

        public PixelCanvas()
        {
            DoubleBuffered = true;
            BackColor = Color.White;
            SetStyle(ControlStyles.ResizeRedraw, true);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            if (Sprite == null) return;
            int scale = Math.Max(1, Math.Min(ClientSize.Width, ClientSize.Height) / Sprite.Size);
            using (var image = new Bitmap(Sprite.Size, Sprite.Size))
            {
                Color[,] pixels = Sprite.Frames[Frame];
                for (int y = 0; y < Sprite.Size; y++)
                    for (int x = 0; x < Sprite.Size; x++) image.SetPixel(x, y, pixels[x, y]);
                e.Graphics.InterpolationMode = InterpolationMode.NearestNeighbor;
                e.Graphics.PixelOffsetMode = PixelOffsetMode.Half;
                e.Graphics.DrawImage(image, new Rectangle(0, 0, Sprite.Size * scale, Sprite.Size * scale));
            }
        }

        void PaintPixel(MouseEventArgs e)
        {
            if (!Editable || Sprite == null || e.Button != MouseButtons.Left) return;
            int scale = Math.Max(1, Math.Min(ClientSize.Width, ClientSize.Height) / Sprite.Size);
            int x = e.X / scale, y = e.Y / scale;
            if (e.X < 0 || e.Y < 0 || x >= Sprite.Size || y >= Sprite.Size) return;
            if (Sprite.Frames[Frame][x, y].ToArgb() == Ink.ToArgb()) return;
            Sprite.Frames[Frame][x, y] = Ink;
            Invalidate();
            if (PixelsChanged != null) PixelsChanged(this, EventArgs.Empty);
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (Editable && Sprite != null && e.Button == MouseButtons.Left && StrokeStarted != null)
                StrokeStarted(this, EventArgs.Empty);
            PaintPixel(e);
        }
        protected override void OnMouseMove(MouseEventArgs e) { base.OnMouseMove(e); PaintPixel(e); }
    }

    public sealed class Editor : Form
    {
        readonly PixelCanvas canvas = new PixelCanvas { Editable = true, Dock = DockStyle.Fill };
        readonly PixelCanvas preview = new PixelCanvas { Dock = DockStyle.Fill };
        readonly NumericUpDown frameNumber = new NumericUpDown { Minimum = 0, Maximum = 0, Width = 70 };
        readonly ComboBox animationKind = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Width = 160 };
        readonly TextBox script = new TextBox { Multiline = true, AcceptsReturn = true, AcceptsTab = true, ScrollBars = ScrollBars.Both, WordWrap = false, Dock = DockStyle.Fill, Font = new Font(FontFamily.GenericMonospace, 10) };
        readonly FlowLayoutPanel palette = new FlowLayoutPanel { AutoSize = true, Dock = DockStyle.Top };
        readonly Label status = new Label { Dock = DockStyle.Bottom, Height = 28, AutoEllipsis = true };
        readonly Timer timer = new Timer { Interval = 10 };
        readonly Stopwatch clock = new Stopwatch();
        readonly Dictionary<string, string> hashes = new Dictionary<string, string>();
        readonly List<Action> undo = new List<Action>();
        Sprite sprite;
        string folder, entrance, idle, originalEntrance, originalIdle;
        bool dirty, spriteDirty, changing;
        Player player;
        long playedTicks;

        public static void Run(string path)
        {
            using (var editor = new Editor())
            {
                if (!String.IsNullOrEmpty(path)) editor.LoadPokemon(path);
                Application.Run(editor);
            }
        }

        public Editor()
        {
            Text = "Pokémon sprite and animation editor";
            Width = 1100; Height = 760; MinimumSize = new Size(850, 600);
            var toolbar = new FlowLayoutPanel { Dock = DockStyle.Top, AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, Padding = new Padding(4) };
            toolbar.Controls.Add(Button("Open Pokémon…", OpenPokemon));
            toolbar.Controls.Add(Button("Save", SavePokemon));
            toolbar.Controls.Add(new Label { Text = "Frame:", AutoSize = true, Padding = new Padding(8, 8, 0, 0) });
            toolbar.Controls.Add(frameNumber);
            toolbar.Controls.Add(Button("Duplicate frame", DuplicateFrame));
            toolbar.Controls.Add(Button("Undo sprite edit", UndoSprite));
            toolbar.Controls.Add(new Label { Text = "Animation:", AutoSize = true, Padding = new Padding(8, 8, 0, 0) });
            animationKind.Items.AddRange(new object[] { "Entrance", "Idle" });
            toolbar.Controls.Add(animationKind);
            toolbar.Controls.Add(Button("Play", Play));
            toolbar.Controls.Add(Button("Stop", Stop));

            var layout = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 2, RowCount = 1, Padding = new Padding(8) };
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 55));
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 45));
            var left = new TableLayoutPanel { Dock = DockStyle.Fill, RowCount = 3 };
            left.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            left.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            left.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            left.Controls.Add(new Label { Text = "Paint: select a color, then drag on the sprite", AutoSize = true }, 0, 0);
            left.Controls.Add(palette, 0, 1);
            left.Controls.Add(canvas, 0, 2);
            var right = new TableLayoutPanel { Dock = DockStyle.Fill, RowCount = 4 };
            right.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            right.RowStyles.Add(new RowStyle(SizeType.Percent, 50));
            right.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            right.RowStyles.Add(new RowStyle(SizeType.Percent, 50));
            right.Controls.Add(new Label { Text = "Preview (about 59.7 game frames/second)", AutoSize = true }, 0, 0);
            right.Controls.Add(preview, 0, 1);
            right.Controls.Add(new Label { Text = "Script: frame N, duration; setrepeat / dorepeat / endanim", AutoSize = true, MaximumSize = new Size(350, 0) }, 0, 2);
            right.Controls.Add(script, 0, 3);
            layout.Controls.Add(left, 0, 0); layout.Controls.Add(right, 1, 0);
            Controls.Add(layout); Controls.Add(toolbar); Controls.Add(status);

            frameNumber.ValueChanged += delegate { if (sprite != null) { canvas.Frame = (int)frameNumber.Value; canvas.Invalidate(); } };
            script.TextChanged += delegate { if (!changing && sprite != null) { dirty = true; Stop(null, null); UpdateTitle(); } };
            animationKind.SelectedIndexChanged += delegate { SwitchScript(); };
            canvas.PixelsChanged += delegate { dirty = spriteDirty = true; preview.Invalidate(); UpdateTitle(); };
            canvas.StrokeStarted += delegate {
                int frame = canvas.Frame;
                Color[,] before = (Color[,])sprite.Frames[frame].Clone();
                AddUndo(delegate { sprite.Frames[frame] = before; });
            };
            timer.Tick += delegate { TickPreview(); };
            FormClosing += delegate(object sender, FormClosingEventArgs e) { if (!ConfirmDiscard()) e.Cancel = true; };
            animationKind.SelectedIndex = 0;
        }

        static Button Button(string text, EventHandler handler)
        {
            var button = new Button { Text = text, AutoSize = true };
            button.Click += handler;
            return button;
        }

        void UpdateTitle() { Text = "Pokémon sprite and animation editor" + (folder == null ? "" : " — " + Path.GetFileName(folder)) + (dirty ? " *" : ""); }
        bool ConfirmDiscard() { return !dirty || MessageBox.Show(this, "Discard unsaved sprite and animation changes?", "Unsaved changes", MessageBoxButtons.YesNo, MessageBoxIcon.Warning) == DialogResult.Yes; }
        static string Hash(string path)
        {
            using (var sha = SHA256.Create())
            using (var file = File.OpenRead(path)) return Convert.ToBase64String(sha.ComputeHash(file));
        }

        static string EditLines(string text)
        {
            return text.Replace("\r\n", "\n").Replace("\n", "\r\n");
        }

        void OpenPokemon(object sender, EventArgs e)
        {
            if (!ConfirmDiscard()) return;
            using (var dialog = new OpenFileDialog { Filter = "Pokémon front sprite (front.png)|front.png|PNG images|*.png", Title = "Choose a Pokémon's front.png" })
                if (dialog.ShowDialog(this) == DialogResult.OK)
                    try { LoadPokemon(dialog.FileName); }
                    catch (Exception ex) { ShowError(ex); }
        }

        public void LoadPokemon(string path)
        {
            string dir = Directory.Exists(path) ? Path.GetFullPath(path) : Path.GetDirectoryName(Path.GetFullPath(path));
            string png = Path.Combine(dir, "front.png"), a = Path.Combine(dir, "anim.asm"), b = Path.Combine(dir, "anim_idle.asm");
            var loaded = Sprite.Load(png);
            string textA = EditLines(File.ReadAllText(a)), textB = EditLines(File.ReadAllText(b));
            Animation.Parse(textA, loaded.Frames.Count);
            Animation.Parse(textB, loaded.Frames.Count);
            var newHashes = new Dictionary<string, string>();
            foreach (string file in new[] { png, a, b }) newHashes[file] = Hash(file);
            string back = Path.Combine(dir, "back.png");
            if (File.Exists(back)) newHashes[back] = Hash(back);
            Stop(null, null);
            folder = dir; sprite = loaded; entrance = textA; idle = textB;
            originalEntrance = textA; originalIdle = textB;
            hashes.Clear(); foreach (var item in newHashes) hashes.Add(item.Key, item.Value);
            undo.Clear();
            changing = true;
            animationKind.SelectedIndex = 0;
            script.Text = entrance;
            frameNumber.Maximum = sprite.Frames.Count - 1; frameNumber.Value = 0;
            canvas.Sprite = preview.Sprite = sprite; canvas.Frame = preview.Frame = 0;
            palette.Controls.Clear();
            foreach (Color color in sprite.Colors)
            {
                Color selectedColor = color;
                var button = new Button { BackColor = color.A == 0 ? Color.White : color, Width = 38, Height = 30, FlatStyle = FlatStyle.Flat };
                button.Click += delegate {
                    canvas.Ink = selectedColor;
                    foreach (Button swatch in palette.Controls) swatch.FlatAppearance.BorderSize = swatch == button ? 3 : 1;
                    status.Text = "Paint color selected.";
                };
                palette.Controls.Add(button);
            }
            canvas.Ink = sprite.Colors[0];
            ((Button)palette.Controls[0]).FlatAppearance.BorderSize = 3;
            changing = false; dirty = false; spriteDirty = sprite.HadTransparency; UpdateTitle();
            canvas.Invalidate(); preview.Invalidate();
            status.Text = sprite.Frames.Count + " frames, " + sprite.Size + "×" + sprite.Size + " pixels. Edits use the existing palette.";
            if (sprite.HadTransparency) status.Text += " Transparent pixels will become white on save.";
        }

        void SwitchScript()
        {
            if (changing || sprite == null) return;
            Stop(null, null);
            if (animationKind.SelectedIndex == 0) idle = script.Text; else entrance = script.Text;
            changing = true; script.Text = animationKind.SelectedIndex == 0 ? entrance : idle; changing = false;
        }

        void DuplicateFrame(object sender, EventArgs e)
        {
            if (sprite == null) return;
            try
            {
                sprite.CloneFrame((int)frameNumber.Value);
                AddUndo(delegate { sprite.Frames.RemoveAt(sprite.Frames.Count - 1); });
                frameNumber.Maximum = sprite.Frames.Count - 1;
                frameNumber.Value = sprite.Frames.Count - 1;
                dirty = spriteDirty = true; UpdateTitle();
                status.Text = "Duplicated frame " + frameNumber.Value + ". Reference it in either script.";
            }
            catch (Exception ex) { ShowError(ex); }
        }

        void AddUndo(Action action)
        {
            if (undo.Count == 100) undo.RemoveAt(0);
            undo.Add(action);
        }

        void UndoSprite(object sender, EventArgs e)
        {
            if (sprite == null || undo.Count == 0) return;
            Stop(null, null);
            undo[undo.Count - 1]();
            undo.RemoveAt(undo.Count - 1);
            frameNumber.Maximum = sprite.Frames.Count - 1;
            canvas.Frame = (int)frameNumber.Value;
            canvas.Invalidate(); preview.Invalidate();
            dirty = spriteDirty = true; UpdateTitle();
            status.Text = "Undid the last sprite edit.";
        }

        void Play(object sender, EventArgs e)
        {
            if (sprite == null) return;
            try
            {
                player = new Player(Animation.Parse(script.Text, sprite.Frames.Count));
                player.Advance();
                preview.Frame = player.Frame; preview.Invalidate();
                playedTicks = 0; clock.Restart(); timer.Start();
                status.Text = "Playing " + animationKind.Text.ToLowerInvariant() + " animation.";
            }
            catch (Exception ex) { Stop(null, null); ShowError(ex); }
        }

        void TickPreview()
        {
            if (player == null) return;
            try
            {
                long due = clock.ElapsedMilliseconds * 4194304 / 70224000;
                while (playedTicks < due && !player.Finished) { player.Advance(); playedTicks++; }
                preview.Frame = player.Frame; preview.Invalidate();
                if (player.Finished) { timer.Stop(); clock.Stop(); status.Text = "Animation finished; returned to base frame."; }
            }
            catch (Exception ex) { Stop(null, null); ShowError(ex); }
        }

        void Stop(object sender, EventArgs e)
        {
            timer.Stop(); clock.Stop(); player = null;
            if (sprite != null) { preview.Frame = 0; preview.Invalidate(); }
        }

        void SavePokemon(object sender, EventArgs e)
        {
            if (sprite == null) return;
            try
            {
                string a = animationKind.SelectedIndex == 0 ? script.Text : entrance;
                string b = animationKind.SelectedIndex == 1 ? script.Text : idle;
                Animation.ValidatePlayback(Animation.Parse(a, sprite.Frames.Count));
                Animation.ValidatePlayback(Animation.Parse(b, sprite.Frames.Count));
                sprite.ValidatePalette();
                int count = sprite.TileCount();
                int limit = sprite.Size / 8 * (sprite.Size / 8) + 205;
                if (count > limit) throw new InvalidDataException("Sprite uses " + count + " unique tiles; the safe limit for this size is " + limit + ".");
                foreach (var item in hashes)
                    if (Hash(item.Key) != item.Value)
                        throw new IOException(Path.GetFileName(item.Key) + " changed on disk. Reload it before saving to avoid overwriting external edits.");

                string png = Path.Combine(folder, "front.png");
                string anim = Path.Combine(folder, "anim.asm"), idlePath = Path.Combine(folder, "anim_idle.asm");
                var changes = new Dictionary<string, string>();
                string token = Guid.NewGuid().ToString("N");
                try
                {
                    if (spriteDirty)
                    {
                        changes.Add(png, png + "." + token + ".tmp");
                        sprite.Save(changes[png]);
                    }
                    if (a != originalEntrance)
                    {
                        changes.Add(anim, anim + "." + token + ".tmp");
                        File.WriteAllText(changes[anim], a, new UTF8Encoding(false));
                    }
                    if (b != originalIdle)
                    {
                        changes.Add(idlePath, idlePath + "." + token + ".tmp");
                        File.WriteAllText(changes[idlePath], b, new UTF8Encoding(false));
                    }
                    var replaced = new List<string>();
                    try
                    {
                        foreach (var item in changes)
                        {
                            File.Replace(item.Value, item.Key, item.Key + "." + token + ".bak");
                            replaced.Add(item.Key);
                        }
                    }
                    catch
                    {
                        foreach (string file in replaced.AsEnumerable().Reverse())
                            File.Replace(file + "." + token + ".bak", file, null);
                        throw;
                    }
                    foreach (string file in replaced) File.Delete(file + "." + token + ".bak");
                }
                finally { foreach (string temp in changes.Values) if (File.Exists(temp)) File.Delete(temp); }
                originalEntrance = entrance = a; originalIdle = idle = b;
                foreach (string file in hashes.Keys.ToArray()) hashes[file] = Hash(file);
                undo.Clear();
                sprite.HadTransparency = false;
                dirty = spriteDirty = false; UpdateTitle();
                status.Text = "Saved source files. Run make to regenerate in-game graphics (" + count + " tiles).";
            }
            catch (Exception ex) { ShowError(ex); }
        }

        void ShowError(Exception ex) { MessageBox.Show(this, ex.Message, "Pokémon editor", MessageBoxButtons.OK, MessageBoxIcon.Error); }
    }
}

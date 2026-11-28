enum CaptureMode {
  single('Single'),
  multi('Multi'),
  video('Video'),
  scan('Scan');

  final String label;
  const CaptureMode(this.label);
}

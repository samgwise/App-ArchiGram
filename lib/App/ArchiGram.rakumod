unit module App::ArchiGram;

use App::ArchiGram::Core :ALL;
use App::ArchiGram::CLI :ALL;

=begin pod

=head1 NAME

App::ArchiGram - Platform architecture diagram generator from data files to SVG

=head1 SYNOPSIS

=begin code :lang<raku>

use App::ArchiGram;

# Create ArchiGram instance
my $archigram = ArchiGram.new;

# Load palettes
$archigram.load-palette('data/palettes/web-cloud.json');
$archigram.load-palette('data/palettes/iot-soc.json');

# Load and render a diagram
my $diagram = $archigram.load-diagram('data/examples/simple-web-app.json');
my $svg-content = $archigram.render-diagram($diagram, 'output.svg');

# Or use the CLI
my $cli = CLI.new;
$cli.run(@*ARGS);

=end code

=head1 DESCRIPTION

App::ArchiGram is a Raku-based tool for generating platform architecture diagrams
from structured data files. It supports:

=item Palette-based visual elements with reusable components
=item JSON data format (with future YAML support planned)
=item SVG output with clean, scalable vector graphics
=item Flexible connection system between elements
=item Command-line interface for easy automation

=head1 CLASSES

=head2 ArchiGram

Main application class from App::ArchiGram::Core. Provides methods for loading
palettes, processing diagrams, and generating SVG output.

=head2 CLI

Command-line interface from App::ArchiGram::CLI. Provides a user-friendly
command-line tool for common operations.

=head1 AUTHOR

Samuel Gillespie <samuel.gillespie@sydney.edu.au>

=head1 COPYRIGHT AND LICENSE

Copyright 2025 Samuel Gillespie

This library is free software; you can redistribute it and/or modify it under the Artistic License 2.0.

=end pod

# Re-export main classes for convenience
our $ArchiGram is export(:DEFAULT) = ArchiGram;
our $CLI is export(:DEFAULT) = CLI;

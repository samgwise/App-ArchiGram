unit module App::ArchiGram::CLI;

use App::ArchiGram::Core :ALL;

=begin pod

=head1 NAME

App::ArchiGram::CLI - Command-line interface for ArchiGram

=head1 DESCRIPTION

This module provides a command-line interface for the ArchiGram architecture
diagram generation tool.

=end pod

#| Command-line interface for ArchiGram
class CLI is export {
    has ArchiGram $.app .= new;
    
    #| Main CLI entry point
    method run(@args) {
        if @args.elems == 0 {
            self.show-help();
            return;
        }
        
        my $command = @args[0];
        my @command-args = @args[1..*];
        
        given $command {
            when 'help' | '-h' | '--help' {
                self.show-help();
            }
            when 'version' | '-v' | '--version' {
                self.show-version();
            }
            when 'load-palette' {
                self.load-palette(@command-args);
            }
            when 'list-palettes' {
                self.list-palettes();
            }
            when 'render' {
                self.render-diagram(@command-args);
            }
            when 'validate' {
                self.validate-diagram(@command-args);
            }
            default {
                say "Unknown command: $command";
                say "Use 'help' to see available commands.";
                exit(1);
            }
        }
    }
    
    method show-help() {
        say q:to/HELP/;
        ArchiGram - Platform Architecture Diagram Generator
        
        USAGE:
            archigram <command> [options]
        
        COMMANDS:
            help                     Show this help message
            version                  Show version information
            load-palette <file>      Load a palette from JSON file
            list-palettes            List all loaded palettes
            render <diagram> [svg]   Render diagram to SVG (optional output file)
            validate <diagram>       Validate a diagram file
        
        EXAMPLES:
            archigram load-palette data/palettes/web-cloud.json
            archigram render data/examples/simple-web-app.json output.svg
            archigram validate data/examples/iot-dashboard.json
        
        For more information, visit: https://github.com/your-repo/App-ArchiGram
        HELP
    }
    
    method show-version() {
        say "ArchiGram v0.0.1";
        say "Platform Architecture Diagram Generator";
    }
    
    method load-palette(@args) {
        unless @args.elems >= 1 {
            say "Error: load-palette requires a file path";
            say "Usage: archigram load-palette <file>";
            exit(1);
        }
        
        my $file = @args[0];
        
        try {
            my $palette = $.app.load-palette($file);
            say "✓ Loaded palette: {$palette.name} ({$palette.element-count} elements)";
        }
        CATCH {
            default {
                say "✗ Error loading palette: $_";
                exit(1);
            }
        }
    }
    
    method list-palettes() {
        my @palette-ids = $.app.list-palettes();
        
        if @palette-ids.elems == 0 {
            say "No palettes loaded.";
            say "Use 'load-palette' to load palette files.";
            return;
        }
        
        say "Loaded palettes:";
        for @palette-ids -> $id {
            my $palette = $.app.get-palette($id);
            say "  • {$palette.name} ($id) - {$palette.element-count} elements";
        }
    }
    
    method render-diagram(@args) {
        unless @args.elems >= 1 {
            say "Error: render requires a diagram file path";
            say "Usage: archigram render <diagram-file> [output-file.svg]";
            exit(1);
        }
        
        my $diagram-file = @args[0];
        my $output-file = @args.elems >= 2 ?? @args[1] !! Str;
        
        try {
            # Load diagram
            my $diagram = $.app.load-diagram($diagram-file);
            say "✓ Loaded diagram: {$diagram.name}";
            
            # Auto-load referenced palettes if they exist
            for $diagram.palette-refs -> $palette-id {
                unless $.app.get-palette($palette-id) {
                    my $palette-file = "data/palettes/{$palette-id}.json";
                    if $palette-file.IO.e {
                        say "  Loading referenced palette: $palette-file";
                        $.app.load-palette($palette-file);
                    }
                }
            }
            
            # Render diagram
            my $svg-content = $.app.render-diagram($diagram, $output-file);
            
            if $output-file {
                say "✓ Rendered diagram to: $output-file";
            } else {
                say "SVG Output:";
                say $svg-content;
            }
        }
        CATCH {
            default {
                say "✗ Error rendering diagram: $_";
                exit(1);
            }
        }
    }
    
    method validate-diagram(@args) {
        unless @args.elems >= 1 {
            say "Error: validate requires a diagram file path";
            say "Usage: archigram validate <diagram-file>";
            exit(1);
        }
        
        my $diagram-file = @args[0];
        
        try {
            my $diagram = $.app.load-diagram($diagram-file);
            my @errors = $diagram.validate();
            
            if @errors.elems == 0 {
                say "✓ Diagram is valid: {$diagram.name}";
                say "  Instances: {$diagram.instance-count}";
                say "  Flows: {$diagram.flow-count}";
                say "  Referenced palettes: {$diagram.palette-refs.join(', ')}";
            } else {
                say "✗ Diagram validation failed:";
                for @errors -> $error {
                    say "  • $error";
                }
                exit(1);
            }
        }
        CATCH {
            default {
                say "✗ Error validating diagram: $_";
                exit(1);
            }
        }
    }
}

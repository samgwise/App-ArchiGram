unit module App::ArchiGram::Core;

use App::ArchiGram::Palette :ALL;
use App::ArchiGram::Diagram :ALL;
use App::ArchiGram::DataLoader::Role :ALL;
use App::ArchiGram::DataLoader::JSON :ALL;
use App::ArchiGram::Renderer::SVG :ALL;

=begin pod

=head1 NAME

App::ArchiGram::Core - Core application functionality and orchestration

=head1 DESCRIPTION

This module provides the main application logic for ArchiGram, including
palette management, diagram processing, and rendering coordination.

=end pod

#| Main ArchiGram application class
class ArchiGram is export {
    has %.palettes;                    # Loaded palettes by ID
    has DataLoader @.data-loaders;     # Available data loaders
    has SVGRenderer $.svg-renderer .= new;
    
    method BUILD() {
        # Register default data loaders
        self.add-data-loader(JSONLoader.new);
    }
    
    method add-data-loader(DataLoader $loader) {
        @!data-loaders.push($loader);
    }
    
    method load-palette(Str $file-path) returns Palette {
        my $loader = self!find-loader($file-path);
        unless $loader {
            die "No suitable loader found for file: $file-path";
        }
        
        my $palette = $loader.load-palette($file-path);
        %!palettes{$palette.id} = $palette;
        $.svg-renderer.add-palette($palette);
        
        return $palette;
    }
    
    method load-diagram(Str $file-path) returns Diagram {
        my $loader = self!find-loader($file-path);
        unless $loader {
            die "No suitable loader found for file: $file-path";
        }
        
        return $loader.load-diagram($file-path);
    }
    
    method get-palette(Str $id) returns Palette {
        return %!palettes{$id};
    }
    
    method list-palettes() returns Array[Str] {
        return Array[Str].new(%!palettes.keys.sort);
    }
    
    method render-diagram(Diagram $diagram, Str $output-file?) returns Str {
        # Ensure all referenced palettes are loaded
        for $diagram.palette-refs -> $palette-id {
            unless %!palettes{$palette-id}:exists {
                warn "Referenced palette '$palette-id' not loaded";
            }
        }
        
        # Validate diagram
        my @errors = $diagram.validate();
        if @errors {
            die "Diagram validation failed:\\n" ~ @errors.join("\\n");
        }
        
        return $.svg-renderer.render-diagram($diagram, $output-file);
    }
    
    method create-simple-diagram(Str :$id!, Str :$name!) returns Diagram {
        return Diagram.new(:$id, :$name);
    }
    
    method !find-loader(Str $file-path) returns DataLoader {
        for @!data-loaders -> $loader {
            return $loader if $loader.can-handle($file-path);
        }
        return DataLoader;
    }
}

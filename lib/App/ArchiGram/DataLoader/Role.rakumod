unit module App::ArchiGram::DataLoader::Role;

use App::ArchiGram::Palette;
use App::ArchiGram::Diagram;

=begin pod

=head1 NAME

App::ArchiGram::DataLoader::Role - Role interface for data loading implementations

=head1 DESCRIPTION

This role defines the interface for loading palettes and diagrams from various
data formats. Implementations for specific formats (JSON, YAML, etc.) should
consume this role.

=end pod

#| Role for data loading implementations  
role DataLoader is export {
    #| Load a palette from a file or data source
    method load-palette(Str $source) returns Palette { ... }
    
    #| Load a diagram from a file or data source
    method load-diagram(Str $source) returns Diagram { ... }
    
    #| Save a palette to a file or data destination
    method save-palette(Palette $palette, Str $destination) returns Bool { ... }
    
    #| Save a diagram to a file or data destination
    method save-diagram(Diagram $diagram, Str $destination) returns Bool { ... }
    
    #| Get supported file extensions for this loader
    method supported-extensions() returns Array[Str] { ... }
    
    #| Validate that a data source can be handled by this loader
    method can-handle(Str $source) returns Bool { ... }
}

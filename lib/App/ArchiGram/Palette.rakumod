unit module App::ArchiGram::Palette;

=begin pod

=head1 NAME

App::ArchiGram::Palette - Core classes for palette and element management

=head1 DESCRIPTION

This module provides the fundamental data structures for managing visual elements
and their collections (palettes) in architecture diagrams.

=end pod

#| Represents a connection point on an element
class ConnectionPoint is export {
    has Str $.id is required;
    has Str $.name is required;
    has Rat $.x is required;      # Relative position on element (0-1)
    has Rat $.y is required;      # Relative position on element (0-1)
    has Str $.direction = 'any';  # 'in', 'out', 'bidirectional', 'any'
    has Str $.type = 'default';   # Connection type for compatibility checking
    
    method gist() {
        "ConnectionPoint<$.id: $.name @ ($.x, $.y)>"
    }
}

#| Represents a visual element that can be placed in diagrams
class Element is export {
    has Str $.id is required;
    has Str $.name is required;
    has Str $.type is required;
    has Str $.description = '';
    has Rat $.width = 100.0;
    has Rat $.height = 60.0;
    has Str $.shape = 'rectangle';  # 'rectangle', 'circle', 'diamond', 'custom'
    has Str $.color = '#e1e4e8';
    has Str $.border-color = '#586069';
    has Rat $.border-width = 1.0;
    has Str $.text-color = '#24292e';
    has Str $.icon;                 # Optional icon/symbol
    has ConnectionPoint @.connection-points;
    has %.metadata;                 # Additional custom properties
    
    method add-connection-point(ConnectionPoint $point) {
        @!connection-points.push($point);
    }
    
    method get-connection-point(Str $id) {
        @!connection-points.first(*.id eq $id);
    }
    
    method gist() {
        "Element<$.id: $.name ($.type)>"
    }
}

#| Collection of related visual elements
class Palette is export {
    has Str $.id is required;
    has Str $.name is required;
    has Str $.description = '';
    has Str $.version = '1.0.0';
    has Element @.elements;
    has %.metadata;
    
    method add-element(Element $element) {
        @!elements.push($element);
    }
    
    method get-element(Str $id) {
        @!elements.first(*.id eq $id);
    }
    
    method get-elements-by-type(Str $type) {
        @!elements.grep(*.type eq $type);
    }
    
    method list-element-ids() {
        @!elements.map(*.id);
    }
    
    method element-count() {
        @!elements.elems;
    }
    
    method gist() {
        "Palette<$.id: $.name ({self.element-count} elements)>"
    }
}

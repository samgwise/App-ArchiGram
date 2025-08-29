unit module App::ArchiGram::Diagram;

use App::ArchiGram::Palette;

=begin pod

=head1 NAME

App::ArchiGram::Diagram - Core classes for diagram creation and flow management

=head1 DESCRIPTION

This module provides classes for creating diagrams by positioning palette elements
and defining flows (connections) between them.

=end pod

#| Represents a positioned element instance in a diagram
class ElementInstance is export {
    has Str $.id is required;           # Unique instance ID
    has Str $.element-id is required;   # Reference to palette element
    has Str $.palette-id is required;   # Reference to source palette
    has Rat $.x = 0.0;                  # Absolute position in diagram
    has Rat $.y = 0.0;                  # Absolute position in diagram
    has Rat $.scale = 1.0;              # Scale factor (1.0 = original size)
    has Rat $.rotation = 0.0;           # Rotation in degrees
    has Str $.label;                    # Optional custom label
    has %.style-overrides;              # Optional style customizations
    has %.metadata;                     # Additional instance-specific data
    
    method gist() {
        "ElementInstance<$.id: $.element-id @ ($.x, $.y)>"
    }
}

#| Represents a connection between two element instances
class Flow is export {
    has Str $.id is required;
    has Str $.name;
    has Str $.from-instance is required;    # Source element instance ID
    has Str $.from-port;                    # Source connection point ID (optional)
    has Str $.to-instance is required;      # Target element instance ID  
    has Str $.to-port;                      # Target connection point ID (optional)
    has Str $.type = 'default';             # Flow type (data, control, etc.)
    has Str $.direction = 'forward';        # 'forward', 'backward', 'bidirectional'
    has Str $.style = 'solid';              # 'solid', 'dashed', 'dotted'
    has Str $.color = '#586069';
    has Rat $.width = 2.0;
    has Str $.label;                        # Optional flow label
    has Str $.arrow-style = 'arrow';        # 'arrow', 'diamond', 'circle', 'none'
    has @.waypoints;                        # Optional intermediate points [(x,y), ...]
    has %.metadata;
    
    method gist() {
        "Flow<$.id: $.from-instance -> $.to-instance>"
    }
}

#| Layout configuration for automatic element positioning
class Layout is export {
    has Str $.type = 'manual';          # 'manual', 'hierarchical', 'circular', 'grid'
    has Rat $.spacing-x = 150.0;        # Horizontal spacing between elements
    has Rat $.spacing-y = 100.0;        # Vertical spacing between elements
    has Str $.direction = 'top-down';   # 'top-down', 'left-right', 'bottom-up', 'right-left'
    has Bool $.auto-route = True;       # Automatically route flow connections
    has %.options;                      # Layout-specific options
    
    method gist() {
        "Layout<$.type: $.direction>"
    }
}

#| Main diagram class that combines elements, flows, and layout
class Diagram is export {
    has Str $.id is required;
    has Str $.name is required;
    has Str $.description = '';
    has Str $.version = '1.0.0';
    has Rat $.width = 800.0;            # Canvas width
    has Rat $.height = 600.0;           # Canvas height
    has Layout $.layout .= new;         # Layout configuration
    has ElementInstance @.instances;    # Positioned elements
    has Flow @.flows;                   # Connections between elements
    has @.palette-refs;                 # Referenced palette IDs
    has %.style;                        # Global diagram styling
    has %.metadata;
    
    method add-instance(ElementInstance $instance) {
        @!instances.push($instance);
        # Add palette reference if not already present
        unless $.palette-refs.grep($instance.palette-id) {
            @!palette-refs.push($instance.palette-id);
        }
    }
    
    method get-instance(Str $id) {
        @!instances.first(*.id eq $id);
    }
    
    method add-flow(Flow $flow) {
        @!flows.push($flow);
    }
    
    method get-flow(Str $id) {
        @!flows.first(*.id eq $id);
    }
    
    method get-flows-from-instance(Str $instance-id) {
        @!flows.grep(*.from-instance eq $instance-id);
    }
    
    method get-flows-to-instance(Str $instance-id) {
        @!flows.grep(*.to-instance eq $instance-id);
    }
    
    method instance-count() {
        @!instances.elems;
    }
    
    method flow-count() {
        @!flows.elems;
    }
    
    method validate() {
        my @errors;
        
        # Check that all flow references point to valid instances
        for @!flows -> $flow {
            unless self.get-instance($flow.from-instance) {
                @errors.push("Flow {$flow.id}: from-instance '{$flow.from-instance}' not found");
            }
            unless self.get-instance($flow.to-instance) {
                @errors.push("Flow {$flow.id}: to-instance '{$flow.to-instance}' not found");
            }
        }
        
        return @errors;
    }
    
    method gist() {
        "Diagram<$.id: $.name ({self.instance-count} instances, {self.flow-count} flows)>"
    }
}

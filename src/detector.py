"""
Animal detector module for Animal Topic API.

This module provides functionality for detecting animal-related
content in topic strings.
"""

from typing import Set


# Predefined list of common animal names
ANIMAL_KEYWORDS: Set[str] = {
    "dog", "cat", "bird", "fish", "horse", "cow", "pig", "sheep",
    "chicken", "duck", "goose", "turkey", "rabbit", "hamster", "guinea pig",
    "mouse", "rat", "ferret", "chinchilla", "gerbil",
    "lion", "tiger", "bear", "elephant", "giraffe", "zebra", "monkey",
    "gorilla", "chimpanzee", "orangutan", "panda", "koala", "kangaroo",
    "wolf", "fox", "deer", "moose", "elk", "bison", "buffalo",
    "snake", "lizard", "turtle", "tortoise", "crocodile", "alligator",
    "frog", "toad", "salamander",
    "whale", "dolphin", "shark", "seal", "sea lion", "walrus", "otter",
    "eagle", "hawk", "owl", "parrot", "penguin", "flamingo", "peacock",
    "butterfly", "bee", "ant", "spider", "scorpion", "beetle",
    "llama", "alpaca", "camel",  # Added llama and related animals
    "dogs", "cats", "birds", "fishes", "horses", "cows", "pigs", "sheep",
    "chickens", "ducks", "geese", "turkeys", "rabbits", "hamsters",
    "mice", "rats", "ferrets", "lions", "tigers", "bears", "elephants",
    "giraffes", "zebras", "monkeys", "gorillas", "pandas", "koalas",
    "kangaroos", "wolves", "foxes", "deer", "snakes", "lizards",
    "turtles", "crocodiles", "alligators", "frogs", "toads",
    "whales", "dolphins", "sharks", "seals", "otters", "eagles",
    "hawks", "owls", "parrots", "penguins", "flamingos", "peacocks",
    "butterflies", "bees", "ants", "spiders", "scorpions", "beetles",
    "llamas", "alpacas", "camels"  # Plural forms
}


def contains_animal(topic: str) -> bool:
    """
    Determine if a topic string contains animal-related content.
    
    This function performs case-insensitive keyword matching against
    a predefined list of common animal names.
    
    Args:
        topic: The topic string to analyze
        
    Returns:
        True if animal content is detected, False otherwise
        
    Requirements: 4.1, 4.3
    """
    if not topic:
        return False
    
    # Convert to lowercase for case-insensitive matching
    topic_lower = topic.lower()
    
    # Check if any animal keyword appears in the topic
    for animal in ANIMAL_KEYWORDS:
        if animal in topic_lower:
            return True
    
    return False

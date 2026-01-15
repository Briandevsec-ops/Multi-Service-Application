// MongoDB initialization script
db = db.getSiblingDB('app');

db.createCollection('items');

// Create indexes for better performance
db.items.createIndex({ "title": 1 });
db.items.createIndex({ "createdAt": -1 });

// Insert sample data
db.items.insertMany([
  {
    title: "Sample Item 1",
    description: "This is the first sample item",
    createdAt: new Date()
  },
  {
    title: "Sample Item 2",
    description: "This is the second sample item",
    createdAt: new Date()
  }
]);

// Create a regular user for the application
db.createUser({
  user: "appuser",
  pwd: "AppUser123!@#",
  roles: [
    {
      role: "readWrite",
      db: "app"
    }
  ]
});

print("Database initialization completed successfully!");

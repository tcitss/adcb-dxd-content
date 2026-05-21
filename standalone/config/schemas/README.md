##Basic description
cd.graphqls is an example of strongly type model schema.

```graphql endpoint doc
type Query {
    "Returns restructured json content from pipeline by component id (ComponentPresentation)"
    getCpContent(
        namespaceId: Int!
        publicationId: Int!
        componentId: Int!
        templateId: Int
    ) : CdContent @dataProvider(dataSource: pipelineComponentPresentation)

    "Returns restructured json content from pipeline by component id (Page)"
    getPageContent(
        namespaceId: Int!
        publicationId: Int!
        pageId: Int!
        templateId: Int
    ) : CdContent @dataProvider(dataSource: pipelinePage)
}
```

##Extension of Content interface
You may extend Content interface and use your own implementation instead of UntypedContent in all existing queries for transforming json string to structured content.
###Model
```graphql
type ArticleContent implements Content {
    id: ID
    implementationName: String @typeName
    type: String @source(path: "$.$type")
    data: ArticleContentBody
}
type ArticleContentBody {
     type: String
     info: String @source(path : "$.Regions[0].ComponentPresentations[0].Component.Title")
}
```

###Query snippet
```graphql endpoint doc
{
  items(filter: {itemTypes: [PAGE],
                 publicationIds: [8],
                 namespaceIds: [1]}
  ) {
    edges {
      node {
        ... on Page {
          content {
            ... on ArticleContent {
              type
              implementationName
              data {
                info
              }
            }
          }
        }
      }
    }
  }
}
```

##Extension of queries & transformation
You may add any number of queries into type Query you need for defining different transformation rules. 
Only arguments and @dataProvider directive declaration are required.
For example method getMyContent may be lightweight version of getContent, and contain only limited number of fields by default.
```graphql endpoint doc
InternalContent{
   header: String
   body: String
   url: String
   ....   
}
MyInternalContent{
   body: String
}
```


##Directives
Directives allows to transform json structure, add server define content, etc.

###@typeSource
####Arguments:
path - array of json paths
####Logic 
Copies all fields from object in $path into declared object.
####Example
#####Source json 
```json
{
   "Page": {
      "Article": {
        "body": {
           "content" : "test",
           "image": "image"
        },
        "header" : "content header"
      }     
   }
}
```

#####Model
```graphql endpoint doc
   type Page {
       article : Article @typeSource(path: ['$.body'])
   }
   
   type Article {
      header: String 
   }
```

#####Query snippet
```graphql endpoint doc
{
     Page: {
        Article: {
          content 
          image
          header
        }
     }
}
```

#####Result 
```json
{
  "data": {
    "Page": {
       "Article": {
          "content" : "test",
          "image": "image",
          "header": "content header"
       }
    }     
 }
}
 ```
    
###@source  
####Arguments:
path - json relative path.
####Logic 
Remap field to another field by path (relative path from current position). 
#####Source json 
```json
 {
   "Page": {
      "Article": {
        "body": {
           "content" : "test content",
           "image": "image"
        },
        "header" : "content header"
      }     
   }
}
```

#####Model
```graphql endpoint doc
   type Page {
       articleBody : String @source(path: "$.Article.body.content")       
   }
```
#####Query snippet
```graphql endpoint doc
{
  getContent() {
     Page: {
        articleBody
    }
  }
}
```
#####Result 
```json
{
  "data": {
       "Page": {
          "articleBody": "test content"
       },
   }
}
```

###@globalSource
####Arguments
path - json global path.
####Logic 
Remap field to another field by global path (allow to map values from upper json fields). 
#####Source json 
```json
{
  "Page": {
      "Article": {
        "body": {
           "content" : "test content",
           "image": "image"
        },
        "header" : "content header"
      },
  }
}
```
#####Model
```graphql endpoint doc
   type Page {
       Article : Article  
   }
   type Article {
      body: Body 
   }
   type Body {
      content : String
      image: String
      header: String @globalSource(path: "$.Article.header")
   }
```
#####Query snippet
```graphql endpoint doc
  getContent() {
     Page {
        Article {
           body {
              header
           }
        }
     }
  }
```

#####Result
```json
{
  "Page": {
      "Article": {
        "body": {
          "header" : "content header"
        }
      }
  }
}
```

###@raw
####Logic
Return object json as string.
#####Source json 
```json
{
  "Page": {
      "content" : "test content",
      "header" : "content header"
  }     
}
```

#####Model
```graphql endpoint doc
   type Page {
       rawContent : String @raw
   }
```
#####Query snippet
```graphql endpoint doc
  getContent() {
     rawContent
  }
```
#####Result 
```json
{
  "data": {
     "rawContent": "Page\" :{\"content\" : \"test content\", \"header\" : \"content header\"}}"
  }
}
```

###@typeName
####Logic
Returns name of type in field, where annotation declared
#####Source json
```json
{
  "Page": {
      "content" : "test content"
  }     
}
```
#####Model
```graphql endpoint doc
   type PageWithContent {
       typeName : String @typeName
   }
```

#####Query snippet
```graphql endpoint doc
  getContent() {
     typeName
  }
```

#####Result 
```json
{
  "data": {
     "typeName": "PageWithContent"
  }
}
```

###@semantic
####Logic
Returns data, defined in schema definitions.  
#####Source json
```json
{
  "Page": {
      "content" : "test content"
  }     
}
```

#####Model
```graphql endpoint doc
   type Page {
       semanticData : SemanticProperty @semantic(prefix: "P" schema : "http://schema.org")
   }
```

#####Query snippet
```graphql endpoint doc
  getContent() {
     semanticData {
        prefix
        schema
     }
  }
```
  
#####Result 
```json
{
  "data": {
     "semanticData": {
         "prefix": "P",
         "schema": "http://schema.org"
     }
  }
}
```

###@dataProvider
####Logic
Allows to define data source of json. Currently supports 3 sources:
- pipelineComponent

  Component json content from pipeline

- pipelineComponentPresentation

  ComponentPresentation json content from pipeline

- pipelinePage

  Page json content from pipeline

#####Model
```graphql endpoint doc
type Query {
   getContent() : InternalContent @dataProvider(dataSource: pipelinePage)
}
```
